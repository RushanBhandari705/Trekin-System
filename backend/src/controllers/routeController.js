const db = require('../config/db');

/**
 * Fetch all trekking routes along with their ordered checkpoints.
 * Reusable helper shared across route listing and officer offline bootstrap.
 */
async function fetchRoutesWithCheckpoints() {
  const routesRes = await db.query(
    `SELECT route_id, route_name, region, difficulty, estimated_days
     FROM routes
     ORDER BY route_id ASC`
  );

  const checkpointsRes = await db.query(
    `SELECT checkpoint_id, route_id, checkpoint_name, sequence_order, altitude_meters
     FROM checkpoints
     ORDER BY route_id ASC, sequence_order ASC`
  );

  const checkpointsByRoute = new Map();
  for (const cp of checkpointsRes.rows) {
    if (!checkpointsByRoute.has(cp.route_id)) {
      checkpointsByRoute.set(cp.route_id, []);
    }
    checkpointsByRoute.get(cp.route_id).push({
      checkpointId: cp.checkpoint_id,
      routeId: cp.route_id,
      checkpointName: cp.checkpoint_name,
      sequenceOrder: cp.sequence_order,
      altitudeMeters: cp.altitude_meters,
    });
  }

  return routesRes.rows.map((r) => ({
    routeId: r.route_id,
    routeName: r.route_name,
    region: r.region,
    difficulty: r.difficulty,
    estimatedDays: r.estimated_days,
    checkpoints: checkpointsByRoute.get(r.route_id) || [],
  }));
}

/**
 * GET /routes
 * Return all routes and checkpoints (authenticated).
 */
const listRoutes = async (req, res) => {
  try {
    const routes = await fetchRoutesWithCheckpoints();
    return res.status(200).json({ routes });
  } catch (error) {
    console.error('listRoutes error:', error.message);
    return res.status(500).json({ message: 'Internal server error while fetching routes.' });
  }
};

module.exports = {
  fetchRoutesWithCheckpoints,
  listRoutes,
};
