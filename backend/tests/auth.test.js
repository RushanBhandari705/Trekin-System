const db = require('../src/config/db');

const BASE_URL = process.env.TEST_BASE_URL || 'http://localhost:3000';

// Helper for assertions
function assert(condition, message) {
  if (!condition) {
    throw new Error(message || 'Assertion failed');
  }
}

// Cleanup helper: removes all test-generated users
async function cleanupTestUsers() {
  await db.query("DELETE FROM users WHERE email LIKE 'test_%@example.com'");
}

async function runTests() {
  console.log('--- Starting Authentication Test Suite ---');
  console.log(`Target Backend: ${BASE_URL}\n`);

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

  try {
    // Initial cleanup
    await cleanupTestUsers();

    // 1. Register with invalid email/weak password -> 400 with field errors
    await test('1. Register with invalid email/weak password -> 400 with field errors', async () => {
      const res = await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          fullName: 'Test User',
          email: 'invalid-email',
          phone: '123',
          password: 'weak',
          confirmPassword: 'weak',
          nationality: 'Nepali',
        }),
      });

      assert(res.status === 400, `Expected 400, got ${res.status}`);
      const data = await res.json();
      assert(data.errors, 'Expected field errors in response');
      assert(data.errors.email, 'Expected email error');
      assert(data.errors.phone, 'Expected phone error');
      assert(data.errors.password, 'Expected password error');
    });

    // 2. Register a foreign trekker without passport -> 400
    await test('2. Register a foreign trekker without passport -> 400', async () => {
      const res = await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          fullName: 'John Foreigner',
          email: 'test_foreign@example.com',
          phone: '9811112222',
          password: 'Password123',
          confirmPassword: 'Password123',
          nationality: 'American',
          passportNo: '',
        }),
      });

      assert(res.status === 400, `Expected 400, got ${res.status}`);
      const data = await res.json();
      assert(data.errors && data.errors.passportNo, 'Expected passportNo error for foreign trekker');
    });

    // 3. Valid registration -> 201
    await test('3. Valid registration -> 201', async () => {
      const res = await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          fullName: 'Valid Trekker',
          email: 'test_trekker1@example.com',
          phone: '9841000000',
          password: 'Password123',
          confirmPassword: 'Password123',
          nationality: 'Nepali',
        }),
      });

      assert(res.status === 201, `Expected 201, got ${res.status}`);
      const data = await res.json();
      assert(data.message === 'Registration successful', `Unexpected message: ${data.message}`);
    });

    // 4. Duplicate email -> 409
    await test('4. Duplicate email -> 409', async () => {
      const res = await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          fullName: 'Valid Trekker Two',
          email: 'test_trekker1@example.com',
          phone: '9841000001',
          password: 'Password123',
          confirmPassword: 'Password123',
          nationality: 'Nepali',
        }),
      });

      assert(res.status === 409, `Expected 409, got ${res.status}`);
      const data = await res.json();
      assert(data.errors && data.errors.email, 'Expected duplicate email error');
    });

    // 5. Registration that sends role = admin still creates a trekker
    await test('5. Registration that sends role = admin still creates a trekker', async () => {
      const res = await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          fullName: 'Sneaky User',
          email: 'test_sneaky@example.com',
          phone: '9841999999',
          password: 'Password123',
          confirmPassword: 'Password123',
          nationality: 'Nepali',
          role: 'admin', // Should be strictly ignored
        }),
      });

      assert(res.status === 201, `Expected 201, got ${res.status}`);

      // Verify in DB directly
      const dbCheck = await db.query(
        `SELECT r.role_name FROM users u JOIN role r ON u.role_id = r.role_id WHERE u.email = 'test_sneaky@example.com'`
      );
      assert(dbCheck.rows.length === 1, 'User not found in DB');
      assert(dbCheck.rows[0].role_name === 'trekker', `Role was ${dbCheck.rows[0].role_name}, expected trekker`);
    });

    // 6. Wrong password and unknown email -> 401 with the SAME message
    await test('6. Wrong password and unknown email -> 401 with the same message', async () => {
      // Non-existent email
      const resUnknown = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_nonexistent_user_999@example.com',
          password: 'WrongPassword1',
        }),
      });
      assert(resUnknown.status === 401, `Expected 401 for unknown email, got ${resUnknown.status}`);
      const dataUnknown = await resUnknown.json();

      // Existing email with wrong password
      const resWrongPw = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_trekker1@example.com',
          password: 'WrongPassword1',
        }),
      });
      assert(resWrongPw.status === 401, `Expected 401 for wrong password, got ${resWrongPw.status}`);
      const dataWrongPw = await resWrongPw.json();

      assert(
        dataUnknown.message === dataWrongPw.message,
        `Messages do not match! "${dataUnknown.message}" vs "${dataWrongPw.message}"`
      );
      assert(dataUnknown.message === 'Invalid email or password', `Unexpected message: ${dataUnknown.message}`);
    });

    // 7. Correct login -> 200 with token and role trekker
    let trekkerToken = null;
    await test('7. Correct login -> 200 with token and role trekker', async () => {
      const res = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_trekker1@example.com',
          password: 'Password123',
        }),
      });

      assert(res.status === 200, `Expected 200, got ${res.status}`);
      const data = await res.json();
      assert(data.token, 'Expected token in response');
      assert(data.user && data.user.role === 'trekker', `Expected role trekker, got ${data.user?.role}`);
      assert(data.user.name === 'Valid Trekker', `Expected user name "Valid Trekker", got ${data.user?.name}`);
      trekkerToken = data.token;
    });

    // 8. 5 wrong passwords -> account locked (423), even with the correct password afterwards
    await test('8. 5 wrong passwords -> account locked (423), even with the correct password afterwards', async () => {
      // Register user for lockout test
      await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          fullName: 'Lockout Test',
          email: 'test_lockout@example.com',
          phone: '9841555555',
          password: 'Password123',
          confirmPassword: 'Password123',
          nationality: 'Nepali',
        }),
      });

      // Submit wrong password 5 times
      for (let i = 1; i <= 4; i++) {
        const res = await fetch(`${BASE_URL}/auth/login`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            email: 'test_lockout@example.com',
            password: 'WrongPassword999',
          }),
        });
        assert(res.status === 401, `Attempt ${i}: expected 401, got ${res.status}`);
      }

      // 5th attempt locks the account
      const res5th = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_lockout@example.com',
          password: 'WrongPassword999',
        }),
      });
      assert(res5th.status === 423, `5th attempt: expected 423, got ${res5th.status}`);
      const data5th = await res5th.json();
      assert(data5th.message.includes('locked'), `Expected locked message, got: ${data5th.message}`);

      // Attempt login with CORRECT password while locked -> must still return 423
      const resCorrectWhileLocked = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_lockout@example.com',
          password: 'Password123',
        }),
      });
      assert(
        resCorrectWhileLocked.status === 423,
        `Expected 423 with correct password while locked, got ${resCorrectWhileLocked.status}`
      );
    });

    // 9. GET /auth/me with token -> 200; without token or with a fake token -> 401
    await test('9. GET /auth/me with token -> 200; without token or with a fake token -> 401', async () => {
      // With valid token
      const resValid = await fetch(`${BASE_URL}/auth/me`, {
        headers: { Authorization: `Bearer ${trekkerToken}` },
      });
      assert(resValid.status === 200, `Expected 200, got ${resValid.status}`);
      const dataValid = await resValid.json();
      assert(dataValid.token, 'Expected refreshed sliding token');
      assert(dataValid.user.role === 'trekker', 'Expected trekker role');

      // Without token
      const resNoToken = await fetch(`${BASE_URL}/auth/me`);
      assert(resNoToken.status === 401, `Expected 401 without token, got ${resNoToken.status}`);

      // With fake / invalid token
      const resFakeToken = await fetch(`${BASE_URL}/auth/me`, {
        headers: { Authorization: 'Bearer this.is.a.fake.jwt.token' },
      });
      assert(resFakeToken.status === 401, `Expected 401 with fake token, got ${resFakeToken.status}`);
    });

    // 10. Trekker token on /test/admin-only -> 403; on /test/trekker-only -> 200
    await test('10. Trekker token on /test/admin-only -> 403; on /test/trekker-only -> 200', async () => {
      const resAdminOnly = await fetch(`${BASE_URL}/test/admin-only`, {
        headers: { Authorization: `Bearer ${trekkerToken}` },
      });
      assert(resAdminOnly.status === 403, `Expected 403 on admin-only for trekker, got ${resAdminOnly.status}`);

      const resTrekkerOnly = await fetch(`${BASE_URL}/test/trekker-only`, {
        headers: { Authorization: `Bearer ${trekkerToken}` },
      });
      assert(resTrekkerOnly.status === 200, `Expected 200 on trekker-only for trekker, got ${resTrekkerOnly.status}`);
    });

    // 11. Admin account (seeded) can call /test/admin-only -> 200
    await test('11. Admin account (seeded) can call /test/admin-only -> 200', async () => {
      const loginAdmin = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'admin@trek.test',
          password: 'Admin1234',
        }),
      });
      assert(loginAdmin.status === 200, `Admin login failed with status ${loginAdmin.status}`);
      const adminData = await loginAdmin.json();
      assert(adminData.user.role === 'admin', `Expected admin role, got ${adminData.user?.role}`);

      const resAdminRoute = await fetch(`${BASE_URL}/test/admin-only`, {
        headers: { Authorization: `Bearer ${adminData.token}` },
      });
      assert(resAdminRoute.status === 200, `Expected 200 on /test/admin-only for admin, got ${resAdminRoute.status}`);
    });

    // 12. Deactivated user (is_active = false) cannot log in and /auth/me returns 401
    await test('12. Deactivated user (is_active = false) cannot log in and /auth/me returns 401', async () => {
      // Register user
      await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          fullName: 'Deactivated Trekker',
          email: 'test_deactivated@example.com',
          phone: '9841888888',
          password: 'Password123',
          confirmPassword: 'Password123',
          nationality: 'Nepali',
        }),
      });

      // Login to obtain active token before deactivation
      const loginRes = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_deactivated@example.com',
          password: 'Password123',
        }),
      });
      assert(loginRes.status === 200, 'Initial login should succeed');
      const { token: activeToken } = await loginRes.json();

      // Deactivate user in PostgreSQL directly
      await db.query("UPDATE users SET is_active = false WHERE email = 'test_deactivated@example.com'");

      // Attempt login while deactivated -> must fail with 401 generic message
      const loginWhileDeactivated = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_deactivated@example.com',
          password: 'Password123',
        }),
      });
      assert(
        loginWhileDeactivated.status === 401,
        `Expected 401 for deactivated login, got ${loginWhileDeactivated.status}`
      );
      const deactData = await loginWhileDeactivated.json();
      assert(
        deactData.message === 'Invalid email or password',
        `Deactivated login message should match generic error, got: ${deactData.message}`
      );

      // Attempt /auth/me with existing token -> requireAuth checks database is_active and must reject with 401
      const meWhileDeactivated = await fetch(`${BASE_URL}/auth/me`, {
        headers: { Authorization: `Bearer ${activeToken}` },
      });
      assert(
        meWhileDeactivated.status === 401,
        `Expected 401 on /auth/me for deactivated user, got ${meWhileDeactivated.status}`
      );
    });

    // 13. Password management: change password validation, wrong old password -> 400, valid update -> 200
    await test('13. Password management: validation, wrong old password -> 400, valid change -> 200', async () => {
      // 1. Wrong old password
      const resWrongOld = await fetch(`${BASE_URL}/auth/change-password`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${trekkerToken}`,
        },
        body: JSON.stringify({
          oldPassword: 'IncorrectOldPassword1',
          newPassword: 'BrandNewPassword123',
          confirmNewPassword: 'BrandNewPassword123',
        }),
      });
      assert(resWrongOld.status === 400, `Expected 400 for wrong old password, got ${resWrongOld.status}`);

      // 2. Weak new password
      const resWeak = await fetch(`${BASE_URL}/auth/change-password`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${trekkerToken}`,
        },
        body: JSON.stringify({
          oldPassword: 'Password123',
          newPassword: 'weak',
          confirmNewPassword: 'weak',
        }),
      });
      assert(resWeak.status === 400, `Expected 400 for weak new password, got ${resWeak.status}`);

      // 3. Mismatched passwords
      const resMismatch = await fetch(`${BASE_URL}/auth/change-password`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${trekkerToken}`,
        },
        body: JSON.stringify({
          oldPassword: 'Password123',
          newPassword: 'BrandNewPassword123',
          confirmNewPassword: 'DifferentPassword123',
        }),
      });
      assert(resMismatch.status === 400, `Expected 400 for mismatched passwords, got ${resMismatch.status}`);

      // 4. Successful password update
      const resSuccess = await fetch(`${BASE_URL}/auth/change-password`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${trekkerToken}`,
        },
        body: JSON.stringify({
          oldPassword: 'Password123',
          newPassword: 'BrandNewPassword123',
          confirmNewPassword: 'BrandNewPassword123',
        }),
      });
      assert(resSuccess.status === 200, `Expected 200 for valid password update, got ${resSuccess.status}`);
      const successData = await resSuccess.json();
      assert(successData.token, 'Expected refreshed token');

      // 5. Verify login with old password now fails
      const resOldLogin = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_trekker1@example.com',
          password: 'Password123',
        }),
      });
      assert(resOldLogin.status === 401, 'Old password should no longer work');

      // 6. Verify login with new password succeeds
      const resNewLogin = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: 'test_trekker1@example.com',
          password: 'BrandNewPassword123',
        }),
      });
      assert(resNewLogin.status === 200, 'New password must succeed for login');
    });
  } finally {
    // Teardown cleanup
    await cleanupTestUsers();
    await db.pool.end();
  }

  console.log(`\n========================================`);
  console.log(`Test Results: ${passed} Passed, ${failed} Failed`);
  console.log(`========================================\n`);

  if (failed > 0) {
    process.exit(1);
  }
}

runTests().catch((err) => {
  console.error('Test Suite encountered fatal error:', err);
  process.exit(1);
});
