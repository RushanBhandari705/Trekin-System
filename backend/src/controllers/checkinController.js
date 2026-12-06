const db = require('../config/db');
const { getQrSigningKey } = require('../utils/qrSigning');
const { fetchRoutesWithCheckpoints } = require('./routeController');

const MAX_SYNC_BATCH = 200;

/**
 * GET /checkins/bootstrap
 * Officer/Admin bootstrap payload: caches routes, checkpoints, recent officer logs,
 * and the QR verification key so officers can validate trekker QR codes 100% offline.
 */
const getBootstrap = async (req, res) => {
  try {
    const routes = await fetchRoutesWithCheckpoints();
    const recentRes = await db.query(
      `SELECT ci.checkin_id, ci.trek_id, ci.checkpoint_id, ci.officer_id,
              ci.checkin_time, ci.synced_at, ci.remarks, ci.client_record_id,
              tp.trek_code, u.full_name AS trekker_name,
              c.checkpoint_name, c.altitude_meters, r.route_name
       FROM check_ins ci
       JOIN trek_plans tp ON ci.trek_id = tp.trek_id
       JOIN users u ON tp.user_id = u.user_id
       JOIN checkpoints c ON ci.checkpoint_id = c.checkpoint_id
       JOIN routes r ON c.route_id = r.route_id
       WHERE ci.officer_id = $1
       ORDER BY ci.checkin_time DESC
       LIMIT 50`,
      [req.user.id]
    );

    const recentCheckins = recentRes.rows.map((row) => ({
      checkinId: row.checkin_id,
      clientRecordId: row.client_record_id,
      trekId: row.trek_id,
      trekCode: row.trek_code,
      trekkerName: row.trekker_name,
      routeName: row.route_name,
      checkpointId: row.checkpoint_id,
      checkpointName: row.checkpoint_name,
      altitudeMeters: row.altitude_meters,
      officerId: row.officer_id,
      checkinTime: row.checkin_time,
      syncedAt: row.synced_at,
      remarks: row.remarks,
    }));

    return res.status(200).json({
      qrVerificationKey: getQrSigningKey(),
      routes,
      recentCheckins,
    });
  } catch (error) {
    console.error('getBootstrap error:', error.message);
    return res.status(500).json({ message: 'Internal server error while preparing offline bootstrap.' });
  }
};

/**
 * POST /checkins/sync
 * Batch upload offline-recorded check-ins from an officer device.
 * Uses client_record_id uniqueness for idempotent deduplication.
 */
const syncCheckins = async (req, res) => {
  try {
    const { checkins } = req.body;

    if (!Array.isArray(checkins) || checkins.length === 0) {
      return res.status(400).json({ message: 'checkins must be a non-empty array.' });
    }

    if (checkins.length > MAX_SYNC_BATCH) {
      return res.status(400).json({
        message: `Batch size cannot exceed ${MAX_SYNC_BATCH} check-ins per request.`,
      });
    }

    const results = [];
    let syncedCount = 0;
    let duplicateCount = 0;
    let rejectedCount = 0;

    for (const item of checkins) {
      const clientRecordId =
        item && typeof item.clientRecordId === 'string' ? item.clientRecordId.trim() : '';

      if (!clientRecordId || clientRecordId.length > 64) {
        rejectedCount++;
        results.push({
          clientRecordId: clientRecordId || null,
          status: 'rejected',
          reason: 'Invalid or missing clientRecordId',
        });
        continue;
      }

      const checkpointId = Number(item.checkpointId);
      if (!Number.isInteger(checkpointId) || checkpointId <= 0) {
        rejectedCount++;
        results.push({
          clientRecordId,
          status: 'rejected',
          reason: 'Invalid checkpointId',
        });
        continue;
      }

      const checkinTimeRaw = item.checkinTime;
      const parsedTime = checkinTimeRaw ? new Date(checkinTimeRaw) : null;
      if (!parsedTime || Number.isNaN(parsedTime.getTime())) {
        rejectedCount++;
        results.push({
          clientRecordId,
          status: 'rejected',
          reason: 'Invalid checkinTime ISO timestamp',
        });
        continue;
      }

      // Verify checkpoint exists
      const cpRes = await db.query(
        'SELECT checkpoint_id, route_id, sequence_order FROM checkpoints WHERE checkpoint_id = $1',
        [checkpointId]
      );
      if (cpRes.rows.length === 0) {
        rejectedCount++;
        results.push({
          clientRecordId,
          status: 'rejected',
          reason: 'Checkpoint does not exist',
        });
        continue;
      }
      const checkpoint = cpRes.rows[0];

      // Resolve trek plan by trekId or fallback trekCode (for manual offline entries)
      let trek = null;
      const trekId = Number(item.trekId);
      const trekCode = typeof item.trekCode === 'string' ? item.trekCode.trim().toUpperCase() : '';

      if (Number.isInteger(trekId) && trekId > 0) {
        const tpRes = await db.query(
          'SELECT trek_id, route_id, status FROM trek_plans WHERE trek_id = $1',
          [trekId]
        );
        trek = tpRes.rows[0] || null;
      } else if (trekCode) {
        const tpRes = await db.query(
          'SELECT trek_id, route_id, status FROM trek_plans WHERE UPPER(trek_code) = $1',
          [trekCode]
        );
        trek = tpRes.rows[0] || null;
      }

      if (!trek) {
        rejectedCount++;
        results.push({
          clientRecordId,
          status: 'rejected',
          reason: 'Trek plan not found',
        });
        continue;
      }

      if (trek.status === 'cancelled') {
        rejectedCount++;
        results.push({
          clientRecordId,
          status: 'rejected',
          reason: 'Trek plan has been cancelled',
        });
        continue;
      }

      if (trek.route_id !== checkpoint.route_id) {
        rejectedCount++;
        results.push({
          clientRecordId,
          status: 'rejected',
          reason: 'Checkpoint does not belong to the trek plan route',
        });
        continue;
      }

      const remarks =
        typeof item.remarks === 'string' && item.remarks.trim() !== ''
          ? item.remarks.trim().slice(0, 500)
          : null;

      // Deduplicated insert via ON CONFLICT (client_record_id) DO NOTHING
      const insertRes = await db.query(
        `INSERT INTO check_ins (
          trek_id, checkpoint_id, officer_id, checkin_time, remarks, client_record_id
        ) VALUES ($1, $2, $3, $4, $5, $6)
        ON CONFLICT (client_record_id) DO NOTHING
        RETURNING checkin_id, synced_at`,
        [trek.trek_id, checkpointId, req.user.id, parsedTime.toISOString(), remarks, clientRecordId]
      );

      if (insertRes.rows.length === 0) {
        duplicateCount++;
        results.push({
          clientRecordId,
          status: 'duplicate',
          trekId: trek.trek_id,
        });
      } else {
        syncedCount++;
        results.push({
          clientRecordId,
          status: 'synced',
          checkinId: insertRes.rows[0].checkin_id,
          syncedAt: insertRes.rows[0].synced_at,
          trekId: trek.trek_id,
        });
      }
    }

    return res.status(200).json({
      message: 'Sync completed',
      summary: {
        total: checkins.length,
        synced: syncedCount,
        duplicates: duplicateCount,
        rejected: rejectedCount,
      },
      results,
    });
  } catch (error) {
    console.error('syncCheckins error:', error.message);
    return res.status(500).json({ message: 'Internal server error during check-in sync.' });
  }
};

/**
 * GET /checkins/checkpoint/:checkpointId
 * Return recent check-in logs recorded at a specific checkpoint.
 */
const getCheckpointCheckins = async (req, res) => {
  try {
    const checkpointId = Number(req.params.checkpointId);
    if (!Number.isInteger(checkpointId) || checkpointId <= 0) {
      return res.status(400).json({ message: 'Invalid checkpointId.' });
    }

    const logsRes = await db.query(
      `SELECT ci.checkin_id, ci.trek_id, ci.checkpoint_id, ci.officer_id,
              ci.checkin_time, ci.synced_at, ci.remarks, ci.client_record_id,
              tp.trek_code, u.full_name AS trekker_name,
              off.full_name AS officer_name,
              c.checkpoint_name, c.altitude_meters, r.route_name
       FROM check_ins ci
       JOIN trek_plans tp ON ci.trek_id = tp.trek_id
       JOIN users u ON tp.user_id = u.user_id
       JOIN users off ON ci.officer_id = off.user_id
       JOIN checkpoints c ON ci.checkpoint_id = c.checkpoint_id
       JOIN routes r ON c.route_id = r.route_id
       WHERE ci.checkpoint_id = $1
       ORDER BY ci.checkin_time DESC
       LIMIT 100`,
      [checkpointId]
    );

    const checkins = logsRes.rows.map((row) => ({
      checkinId: row.checkin_id,
      clientRecordId: row.client_record_id,
      trekId: row.trek_id,
      trekCode: row.trek_code,
      trekkerName: row.trekker_name,
      officerId: row.officer_id,
      officerName: row.officer_name,
      routeName: row.route_name,
      checkpointId: row.checkpoint_id,
      checkpointName: row.checkpoint_name,
      altitudeMeters: row.altitude_meters,
      checkinTime: row.checkin_time,
      syncedAt: row.synced_at,
      remarks: row.remarks,
    }));

    return res.status(200).json({ checkins });
  } catch (error) {
    console.error('getCheckpointCheckins error:', error.message);
    return res.status(500).json({ message: 'Internal server error while fetching checkpoint logs.' });
  }
};

module.exports = {
  getBootstrap,
  syncCheckins,
  getCheckpointCheckins,
};
