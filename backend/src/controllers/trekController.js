const crypto = require('crypto');
const db = require('../config/db');
const { validateTrekPlan } = require('../utils/validation');
const { buildSignedQrPayload, toIsoDate } = require('../utils/qrSigning');

/**
 * Generate a short, human-readable trek code (e.g., TRK-A8F29C).
 */
function generateTrekCode() {
  const randomPart = crypto.randomBytes(3).toString('hex').toUpperCase();
  return `TRK-${randomPart}`;
}

/**
 * Format a joined trek_plans row into API response shape including signed QR payload.
 */
function formatTrekPlanRow(row, checkins = []) {
  const { qrString } = buildSignedQrPayload({
    trekId: row.trek_id,
    trekCode: row.trek_code,
    userId: row.user_id,
    trekkerName: row.trekker_name,
    routeId: row.route_id,
    routeName: row.route_name,
    startDate: row.start_date,
    expectedEndDate: row.expected_end_date,
    emergencyContactName: row.emergency_contact_name,
    emergencyContactPhone: row.emergency_contact_phone,
  });

  return {
    trekId: row.trek_id,
    userId: row.user_id,
    trekkerName: row.trekker_name,
    routeId: row.route_id,
    routeName: row.route_name,
    region: row.region,
    difficulty: row.difficulty,
    estimatedDays: row.estimated_days,
    trekCode: row.trek_code,
    startDate: toIsoDate(row.start_date),
    expectedEndDate: toIsoDate(row.expected_end_date),
    emergencyContactName: row.emergency_contact_name,
    emergencyContactPhone: row.emergency_contact_phone,
    status: row.status,
    createdAt: row.created_at,
    qrPayload: qrString,
    checkins,
  };
}

/**
 * POST /treks
 * Create a new trek plan for the authenticated trekker and return its signed QR payload.
 */
const createTrekPlan = async (req, res) => {
  try {
    const {
      routeId,
      startDate,
      expectedEndDate,
      emergencyContactName,
      emergencyContactPhone,
    } = req.body;

    const validation = validateTrekPlan({
      routeId,
      startDate,
      expectedEndDate,
      emergencyContactName,
      emergencyContactPhone,
    });

    if (!validation.isValid) {
      return res.status(400).json({
        message: 'Validation failed',
        errors: validation.errors,
      });
    }

    const parsedRouteId = Number(routeId);
    const routeRes = await db.query(
      'SELECT route_id, route_name, region, difficulty, estimated_days FROM routes WHERE route_id = $1',
      [parsedRouteId]
    );

    if (routeRes.rows.length === 0) {
      return res.status(404).json({
        message: 'Selected route not found',
        errors: { routeId: 'Selected route does not exist' },
      });
    }

    const route = routeRes.rows[0];
    const trimmedContactName = emergencyContactName.trim();
    const trimmedContactPhone = emergencyContactPhone.trim();

    // Retry trek_code generation on rare unique constraint collision
    let inserted = null;
    for (let attempt = 0; attempt < 5; attempt++) {
      const trekCode = generateTrekCode();
      try {
        const insertRes = await db.query(
          `INSERT INTO trek_plans (
            user_id, route_id, trek_code, start_date, expected_end_date,
            emergency_contact_name, emergency_contact_phone, status
          ) VALUES ($1, $2, $3, $4, $5, $6, $7, 'active')
          RETURNING *`,
          [
            req.user.id,
            parsedRouteId,
            trekCode,
            startDate.trim(),
            expectedEndDate.trim(),
            trimmedContactName,
            trimmedContactPhone,
          ]
        );
        inserted = insertRes.rows[0];
        break;
      } catch (err) {
        if (err.code !== '23505') throw err;
      }
    }

    if (!inserted) {
      return res.status(500).json({ message: 'Failed to generate unique trek code. Please retry.' });
    }

    const plan = formatTrekPlanRow({
      ...inserted,
      trekker_name: req.user.name,
      route_name: route.route_name,
      region: route.region,
      difficulty: route.difficulty,
      estimated_days: route.estimated_days,
    });

    return res.status(201).json({
      message: 'Trek plan created successfully',
      trek: plan,
    });
  } catch (error) {
    console.error('createTrekPlan error:', error.message);
    return res.status(500).json({ message: 'Internal server error while creating trek plan.' });
  }
};

/**
 * GET /treks/mine
 * Return all trek plans owned by the authenticated user along with check-in progress and signed QR payloads.
 */
const getMyTrekPlans = async (req, res) => {
  try {
    const plansRes = await db.query(
      `SELECT tp.*, u.full_name AS trekker_name,
              r.route_name, r.region, r.difficulty, r.estimated_days
       FROM trek_plans tp
       JOIN users u ON tp.user_id = u.user_id
       JOIN routes r ON tp.route_id = r.route_id
       WHERE tp.user_id = $1
       ORDER BY tp.created_at DESC, tp.trek_id DESC`,
      [req.user.id]
    );

    const trekIds = plansRes.rows.map((p) => p.trek_id);
    const checkinsByTrek = new Map();

    if (trekIds.length > 0) {
      const checkinsRes = await db.query(
        `SELECT ci.checkin_id, ci.trek_id, ci.checkpoint_id, ci.checkin_time, ci.remarks,
                c.checkpoint_name, c.sequence_order, c.altitude_meters
         FROM check_ins ci
         JOIN checkpoints c ON ci.checkpoint_id = c.checkpoint_id
         WHERE ci.trek_id = ANY($1::int[])
         ORDER BY ci.checkin_time ASC`,
        [trekIds]
      );

      for (const ci of checkinsRes.rows) {
        if (!checkinsByTrek.has(ci.trek_id)) {
          checkinsByTrek.set(ci.trek_id, []);
        }
        checkinsByTrek.get(ci.trek_id).push({
          checkinId: ci.checkin_id,
          checkpointId: ci.checkpoint_id,
          checkpointName: ci.checkpoint_name,
          sequenceOrder: ci.sequence_order,
          altitudeMeters: ci.altitude_meters,
          checkinTime: ci.checkin_time,
          remarks: ci.remarks,
        });
      }
    }

    const treks = plansRes.rows.map((row) =>
      formatTrekPlanRow(row, checkinsByTrek.get(row.trek_id) || [])
    );

    return res.status(200).json({ treks });
  } catch (error) {
    console.error('getMyTrekPlans error:', error.message);
    return res.status(500).json({ message: 'Internal server error while fetching trek plans.' });
  }
};

/**
 * PATCH /treks/:trekId/cancel
 * Allow trekker to cancel their own active trek plan.
 */
const cancelTrekPlan = async (req, res) => {
  try {
    const trekId = Number(req.params.trekId);
    if (!Number.isInteger(trekId) || trekId <= 0) {
      return res.status(400).json({ message: 'Invalid trek ID.' });
    }

    const result = await db.query(
      `UPDATE trek_plans
       SET status = 'cancelled'
       WHERE trek_id = $1 AND user_id = $2 AND status = 'active'
       RETURNING trek_id, status`,
      [trekId, req.user.id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ message: 'Active trek plan not found.' });
    }

    return res.status(200).json({
      message: 'Trek plan cancelled.',
      trekId: result.rows[0].trek_id,
      status: result.rows[0].status,
    });
  } catch (error) {
    console.error('cancelTrekPlan error:', error.message);
    return res.status(500).json({ message: 'Internal server error while cancelling trek plan.' });
  }
};

/**
 * GET /treks/lookup/:trekCode
 * Online lookup by human-readable trek code (e.g. TRK-A8F29C) for officers/admins.
 */
const lookupTrekByCode = async (req, res) => {
  try {
    const trekCode = String(req.params.trekCode || '').trim().toUpperCase();
    if (!trekCode) {
      return res.status(400).json({ message: 'Trek code is required.' });
    }

    const resPlan = await db.query(
      `SELECT tp.*, u.full_name AS trekker_name, u.phone AS trekker_phone, u.nationality,
              r.route_name, r.region, r.difficulty, r.estimated_days
       FROM trek_plans tp
       JOIN users u ON tp.user_id = u.user_id
       JOIN routes r ON tp.route_id = r.route_id
       WHERE UPPER(tp.trek_code) = $1`,
      [trekCode]
    );

    if (resPlan.rows.length === 0) {
      return res.status(404).json({ message: 'Trek plan not found for that trek code.' });
    }

    const row = resPlan.rows[0];
    return res.status(200).json({
      trek: {
        ...formatTrekPlanRow(row),
        trekkerPhone: row.trekker_phone,
        nationality: row.nationality,
      },
    });
  } catch (error) {
    console.error('lookupTrekByCode error:', error.message);
    return res.status(500).json({ message: 'Internal server error while looking up trek code.' });
  }
};

module.exports = {
  createTrekPlan,
  getMyTrekPlans,
  cancelTrekPlan,
  lookupTrekByCode,
};
