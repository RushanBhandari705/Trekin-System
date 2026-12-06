require('dotenv').config();
const bcrypt = require('bcryptjs');
const app = require('../src/app');
const db = require('../src/config/db');
const { verifyQrPayload } = require('../src/utils/qrSigning');

function assert(condition, message) {
  if (!condition) {
    throw new Error(message || 'Assertion failed');
  }
}

async function cleanupTestData() {
  // Delete check_ins referencing test officers or test trekkers before deleting users
  await db.query(
    `DELETE FROM check_ins
     WHERE officer_id IN (SELECT user_id FROM users WHERE email LIKE 'test_trek_%@example.com')
        OR trek_id IN (
          SELECT trek_id FROM trek_plans
          WHERE user_id IN (SELECT user_id FROM users WHERE email LIKE 'test_trek_%@example.com')
        )`
  );
  await db.query("DELETE FROM users WHERE email LIKE 'test_trek_%@example.com'");
}

async function createAndLoginUser({ fullName, email, password, roleName }) {
  const roleRes = await db.query('SELECT role_id FROM role WHERE role_name = $1', [roleName]);
  assert(roleRes.rows.length > 0, `Role ${roleName} missing`);
  const hash = await bcrypt.hash(password, 4);
  await db.query(
    `INSERT INTO users (full_name, email, phone, password_hash, role_id, nationality, is_active)
     VALUES ($1, $2, '9841000001', $3, $4, 'Nepali', true)`,
    [fullName, email, hash, roleRes.rows[0].role_id]
  );
  return { email, password };
}

async function runTests() {
  let server;
  let baseUrl = process.env.TEST_BASE_URL;
  if (!baseUrl) {
    server = app.listen(0, '127.0.0.1');
    await new Promise((resolve) => server.once('listening', resolve));
    const addr = server.address();
    baseUrl = `http://127.0.0.1:${addr.port}`;
  }

  console.log('--- Starting Trek Plan, QR & Check-in Sync Test Suite ---');
  console.log(`Target Backend: ${baseUrl}\n`);

  let passed = 0;
  let failed = 0;

  async function test(name, fn) {
    try {
      await fn();
      console.log(`  ✓ [PASS] ${name}`);
      passed++;
    } catch (err) {
      console.error(`  ✗ [FAIL] ${name}`);
      console.error(`    Error: ${err.message}`);
      failed++;
    }
  }

  async function login(email, password) {
    const res = await fetch(`${baseUrl}/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password }),
    });
    assert(res.status === 200, `Login failed for ${email}: ${res.status}`);
    return res.json();
  }

  try {
    await cleanupTestData();

    await createAndLoginUser({
      fullName: 'Test Trekker',
      email: 'test_trek_user@example.com',
      password: 'Password123',
      roleName: 'trekker',
    });
    await createAndLoginUser({
      fullName: 'Test Officer',
      email: 'test_trek_officer@example.com',
      password: 'Password123',
      roleName: 'officer',
    });

    const trekkerAuth = await login('test_trek_user@example.com', 'Password123');
    const officerAuth = await login('test_trek_officer@example.com', 'Password123');

    let routes = [];
    let createdTrek = null;

    await test('1. GET /routes returns seeded Nepal routes and ordered checkpoints', async () => {
      const res = await fetch(`${baseUrl}/routes`, {
        headers: { Authorization: `Bearer ${trekkerAuth.token}` },
      });
      assert(res.status === 200, `Expected 200, got ${res.status}`);
      const data = await res.json();
      assert(Array.isArray(data.routes) && data.routes.length >= 3, 'Expected at least 3 seeded routes');
      const ebc = data.routes.find((r) => r.routeName === 'Everest Base Camp');
      assert(ebc && ebc.checkpoints.length >= 6, 'Expected Everest Base Camp checkpoints');
      assert(ebc.checkpoints[0].sequenceOrder === 1, 'Checkpoints should be ordered');
      routes = data.routes;
    });

    await test('2. POST /treks validates fields and rejects bad dates/phone', async () => {
      const res = await fetch(`${baseUrl}/treks`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${trekkerAuth.token}`,
        },
        body: JSON.stringify({
          routeId: routes[0].routeId,
          startDate: '2026-12-15',
          expectedEndDate: '2026-12-10',
          emergencyContactName: 'Sita',
          emergencyContactPhone: '123',
        }),
      });
      assert(res.status === 400, `Expected 400, got ${res.status}`);
      const data = await res.json();
      assert(data.errors.expectedEndDate, 'Expected date order error');
      assert(data.errors.emergencyContactPhone, 'Expected phone validation error');
    });

    await test('3. POST /treks creates plan with unique trekCode and valid HMAC-signed QR payload', async () => {
      const targetRoute = routes.find((r) => r.routeName === 'Everest Base Camp') || routes[0];
      const res = await fetch(`${baseUrl}/treks`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${trekkerAuth.token}`,
        },
        body: JSON.stringify({
          routeId: targetRoute.routeId,
          startDate: '2026-12-10',
          expectedEndDate: '2026-12-22',
          emergencyContactName: 'Sita Thapa',
          emergencyContactPhone: '9841223344',
        }),
      });
      assert(res.status === 201, `Expected 201, got ${res.status}`);
      const data = await res.json();
      assert(data.trek && data.trek.trekCode.startsWith('TRK-'), 'Expected TRK- trekCode');
      assert(typeof data.trek.qrPayload === 'string', 'Expected serialized qrPayload');

      const parsedQr = JSON.parse(data.trek.qrPayload);
      assert(verifyQrPayload(parsedQr) === true, 'QR signature must verify');

      // Tampering test
      const tampered = { ...parsedQr, ecp: '9800000000' };
      assert(verifyQrPayload(tampered) === false, 'Tampered QR payload must fail verification');

      createdTrek = data.trek;
    });

    await test('4. GET /treks/mine returns trekker plans and GET /checkins/bootstrap is restricted to officer/admin', async () => {
      const mineRes = await fetch(`${baseUrl}/treks/mine`, {
        headers: { Authorization: `Bearer ${trekkerAuth.token}` },
      });
      assert(mineRes.status === 200, `Expected 200, got ${mineRes.status}`);
      const mineData = await mineRes.json();
      assert(
        mineData.treks.some((t) => t.trekId === createdTrek.trekId),
        'Created trek must appear in /treks/mine'
      );

      // Trekker must NOT obtain QR verification key
      const forbiddenBootstrap = await fetch(`${baseUrl}/checkins/bootstrap`, {
        headers: { Authorization: `Bearer ${trekkerAuth.token}` },
      });
      assert(forbiddenBootstrap.status === 403, `Expected 403 for trekker, got ${forbiddenBootstrap.status}`);

      // Officer CAN obtain bootstrap
      const officerBootstrap = await fetch(`${baseUrl}/checkins/bootstrap`, {
        headers: { Authorization: `Bearer ${officerAuth.token}` },
      });
      assert(officerBootstrap.status === 200, `Expected 200 for officer, got ${officerBootstrap.status}`);
      const bootData = await officerBootstrap.json();
      assert(typeof bootData.qrVerificationKey === 'string' && bootData.qrVerificationKey.length >= 32);
      assert(Array.isArray(bootData.routes) && bootData.routes.length >= 3);
    });

    await test('5. POST /checkins/sync inserts new check-ins, deduplicates retries, and rejects mismatched route checkpoint', async () => {
      const ebc = routes.find((r) => r.routeId === createdTrek.routeId);
      const otherRoute = routes.find((r) => r.routeId !== createdTrek.routeId);
      const validCheckpoint = ebc.checkpoints[0];
      const wrongRouteCheckpoint = otherRoute.checkpoints[0];
      const clientRecordId = `test-rec-${Date.now()}`;

      // First batch sync
      const syncRes1 = await fetch(`${baseUrl}/checkins/sync`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${officerAuth.token}`,
        },
        body: JSON.stringify({
          checkins: [
            {
              clientRecordId,
              trekId: createdTrek.trekId,
              checkpointId: validCheckpoint.checkpointId,
              checkinTime: new Date().toISOString(),
              remarks: 'Healthy at Lukla gate',
            },
            {
              clientRecordId: `${clientRecordId}-wrong-route`,
              trekId: createdTrek.trekId,
              checkpointId: wrongRouteCheckpoint.checkpointId,
              checkinTime: new Date().toISOString(),
            },
          ],
        }),
      });
      assert(syncRes1.status === 200, `Expected 200, got ${syncRes1.status}`);
      const syncData1 = await syncRes1.json();
      assert(syncData1.summary.synced === 1, `Expected 1 synced, got ${syncData1.summary.synced}`);
      assert(syncData1.summary.rejected === 1, `Expected 1 rejected, got ${syncData1.summary.rejected}`);

      // Retry exact same clientRecordId -> must report duplicate without error
      const syncRes2 = await fetch(`${baseUrl}/checkins/sync`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${officerAuth.token}`,
        },
        body: JSON.stringify({
          checkins: [
            {
              clientRecordId,
              trekCode: createdTrek.trekCode,
              checkpointId: validCheckpoint.checkpointId,
              checkinTime: new Date().toISOString(),
            },
          ],
        }),
      });
      assert(syncRes2.status === 200, `Expected 200 on retry, got ${syncRes2.status}`);
      const syncData2 = await syncRes2.json();
      assert(syncData2.summary.duplicates === 1, 'Expected 1 duplicate on retry');

      // Verify checkpoint logs & trekker /treks/mine reflect the synced check-in
      const logsRes = await fetch(
        `${baseUrl}/checkins/checkpoint/${validCheckpoint.checkpointId}`,
        { headers: { Authorization: `Bearer ${officerAuth.token}` } }
      );
      assert(logsRes.status === 200, `Expected 200 for logs, got ${logsRes.status}`);
      const logsData = await logsRes.json();
      assert(logsData.checkins.some((c) => c.clientRecordId === clientRecordId), 'Log must contain synced check-in');

      const mineRes = await fetch(`${baseUrl}/treks/mine`, {
        headers: { Authorization: `Bearer ${trekkerAuth.token}` },
      });
      const mineData = await mineRes.json();
      const updatedPlan = mineData.treks.find((t) => t.trekId === createdTrek.trekId);
      assert(updatedPlan.checkins.length === 1, 'Trekker plan should show 1 completed check-in');
    });

    await test('6. GET /treks/lookup/:trekCode and PATCH /treks/:trekId/cancel work as expected', async () => {
      const lookupRes = await fetch(`${baseUrl}/treks/lookup/${createdTrek.trekCode}`, {
        headers: { Authorization: `Bearer ${officerAuth.token}` },
      });
      assert(lookupRes.status === 200, `Expected 200 on lookup, got ${lookupRes.status}`);
      const lookupData = await lookupRes.json();
      assert(lookupData.trek.trekCode === createdTrek.trekCode);

      const cancelRes = await fetch(`${baseUrl}/treks/${createdTrek.trekId}/cancel`, {
        method: 'PATCH',
        headers: { Authorization: `Bearer ${trekkerAuth.token}` },
      });
      assert(cancelRes.status === 200, `Expected 200 on cancel, got ${cancelRes.status}`);
      const cancelData = await cancelRes.json();
      assert(cancelData.status === 'cancelled');
    });
  } finally {
    await cleanupTestData();
    await db.pool.end();
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
  }

  console.log(`\n========================================`);
  console.log(`Trek Check-in Test Results: ${passed} Passed, ${failed} Failed`);
  console.log(`========================================\n`);

  if (failed > 0) {
    process.exit(1);
  }
}

runTests().catch((err) => {
  console.error('Test Suite encountered fatal error:', err);
  process.exit(1);
});
