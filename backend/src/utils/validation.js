// Validation utilities for authentication (matches mobile app rules)

const validateFullName = (name) => {
  if (!name || typeof name !== 'string') {
    return 'Full name is required';
  }
  const trimmed = name.trim();
  if (trimmed.length < 2 || trimmed.length > 60) {
    return 'Full name must be between 2 and 60 characters';
  }
  // Letters, spaces, dots, apostrophes, and hyphens allowed
  const nameRegex = /^[A-Za-z\s.'-]+$/;
  if (!nameRegex.test(trimmed)) {
    return 'Full name can only contain letters, spaces, dots, apostrophes, and hyphens';
  }
  return null;
};

const validateEmail = (email) => {
  if (!email || typeof email !== 'string') {
    return 'Email is required';
  }
  const trimmed = email.trim();
  if (trimmed.length > 100) {
    return 'Email cannot exceed 100 characters';
  }
  const emailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;
  if (!emailRegex.test(trimmed)) {
    return 'Invalid email format';
  }
  return null;
};

const validatePhone = (phone) => {
  if (!phone || typeof phone !== 'string') {
    return 'Phone number is required';
  }
  const trimmed = phone.trim();
  const phoneRegex = /^\d{10}$/;
  if (!phoneRegex.test(trimmed)) {
    return 'Phone number must be exactly 10 digits';
  }
  return null;
};

const validatePassword = (password) => {
  if (!password || typeof password !== 'string') {
    return 'Password is required';
  }
  if (password.length < 8 || password.length > 64) {
    return 'Password must be between 8 and 64 characters';
  }
  const hasLetter = /[A-Za-z]/.test(password);
  const hasNumber = /\d/.test(password);
  if (!hasLetter || !hasNumber) {
    return 'Password must contain at least one letter and one number';
  }
  return null;
};

const validateNationality = (nationality) => {
  if (!nationality || typeof nationality !== 'string' || nationality.trim() === '') {
    return 'Nationality is required';
  }
  return null;
};

const validatePassportNo = (passportNo, nationality) => {
  const isNepali = nationality && nationality.trim().toLowerCase() === 'nepali';
  const trimmed = passportNo ? passportNo.trim() : '';

  if (!isNepali) {
    if (!trimmed) {
      return 'Passport number is required for non-Nepali citizens';
    }
  }

  if (trimmed) {
    const passportRegex = /^[a-zA-Z0-9]{6,12}$/;
    if (!passportRegex.test(trimmed)) {
      return 'Passport number must be 6 to 12 alphanumeric characters';
    }
  }

  return null;
};

const validateRegistration = (data) => {
  const errors = {};

  const nameError = validateFullName(data.fullName);
  if (nameError) errors.fullName = nameError;

  const emailError = validateEmail(data.email);
  if (emailError) errors.email = emailError;

  const phoneError = validatePhone(data.phone);
  if (phoneError) errors.phone = phoneError;

  const passwordError = validatePassword(data.password);
  if (passwordError) errors.password = passwordError;

  if (data.password !== data.confirmPassword) {
    errors.confirmPassword = 'Passwords do not match';
  }

  const nationalityError = validateNationality(data.nationality);
  if (nationalityError) errors.nationality = nationalityError;

  const passportError = validatePassportNo(data.passportNo, data.nationality);
  if (passportError) errors.passportNo = passportError;

  return {
    isValid: Object.keys(errors).length === 0,
    errors,
  };
};

const validateIsoDate = (value, label = 'Date') => {
  if (!value || typeof value !== 'string') {
    return `${label} is required`;
  }
  const trimmed = value.trim();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(trimmed)) {
    return `${label} must be in YYYY-MM-DD format`;
  }
  const parsed = new Date(`${trimmed}T00:00:00Z`);
  if (Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== trimmed) {
    return `${label} is not a valid calendar date`;
  }
  return null;
};

const validateTrekPlan = (data) => {
  const errors = {};

  const routeId = Number(data.routeId);
  if (!Number.isInteger(routeId) || routeId <= 0) {
    errors.routeId = 'Please select a valid trekking route';
  }

  const startError = validateIsoDate(data.startDate, 'Start date');
  if (startError) errors.startDate = startError;

  const endError = validateIsoDate(data.expectedEndDate, 'Expected end date');
  if (endError) errors.expectedEndDate = endError;

  if (!startError && !endError) {
    if (data.expectedEndDate.trim() < data.startDate.trim()) {
      errors.expectedEndDate = 'Expected end date must be on or after start date';
    }
  }

  const contactNameError = validateFullName(data.emergencyContactName);
  if (contactNameError) {
    errors.emergencyContactName = contactNameError.replace('Full name', 'Emergency contact name');
  }

  const contactPhoneError = validatePhone(data.emergencyContactPhone);
  if (contactPhoneError) {
    errors.emergencyContactPhone = contactPhoneError.replace('Phone number', 'Emergency contact phone');
  }

  return {
    isValid: Object.keys(errors).length === 0,
    errors,
  };
};

module.exports = {
  validateFullName,
  validateEmail,
  validatePhone,
  validatePassword,
  validateNationality,
  validatePassportNo,
  validateRegistration,
  validateIsoDate,
  validateTrekPlan,
};
