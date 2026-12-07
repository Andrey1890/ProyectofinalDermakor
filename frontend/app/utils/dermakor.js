import config from 'dermakor-ember/config/environment';

export function assetUrl(relativePath) {
  const clean = String(relativePath || '').replace(/^\/+/, '');
  if (!clean) return '';
  if (/^https?:\/\//i.test(clean) || clean.startsWith('data:')) {
    return clean;
  }
  const base = String(config.rootURL || '/').replace(/\/+$/, '');
  return `${base}/${clean}`;
}

export function miniWebpPath(imgPath) {
  const clean = String(imgPath || '').trim();
  if (!clean || !/\.webp$/i.test(clean) || /-400\.webp$/i.test(clean)) {
    return clean;
  }
  return clean.replace(/\.webp$/i, '-400.webp');
}

export function buildWebpSrcset(imgPath) {
  const clean = String(imgPath || '').trim();
  if (!clean || !/\.webp$/i.test(clean) || /-400\.webp$/i.test(clean)) {
    return '';
  }
  const mini = assetUrl(miniWebpPath(clean));
  const full = assetUrl(clean);
  return `${mini} 400w, ${full} 800w`;
}

export function formatMoney(amount) {
  const num = Number(amount);
  const safe = Number.isFinite(num) ? num : 0;
  return `$${safe.toFixed(2)}`;
}

export function isValidLuhn(cardNumber) {
  const digits = String(cardNumber || '').replace(/\D/g, '');
  if (digits.length < 13 || digits.length > 19) return false;
  let sum = 0;
  let alternate = false;
  for (let i = digits.length - 1; i >= 0; i -= 1) {
    let n = Number.parseInt(digits[i], 10);
    if (alternate) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
    alternate = !alternate;
  }
  return sum % 10 === 0;
}

export function isValidExpiry(mmYY) {
  const match = String(mmYY || '')
    .trim()
    .match(/^(\d{2})\s*\/\s*(\d{2})$/);
  if (!match) return false;
  const month = Number.parseInt(match[1], 10);
  const year = 2000 + Number.parseInt(match[2], 10);
  if (month < 1 || month > 12) return false;
  const now = new Date();
  const expDate = new Date(year, month, 0, 23, 59, 59);
  return expDate.getTime() >= now.getTime();
}

export function decodeJwtPayload(token) {
  try {
    const parts = String(token || '').split('.');
    if (parts.length !== 3) return null;
    const base64 = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    const json = decodeURIComponent(
      atob(base64)
        .split('')
        .map((c) => `%${`00${c.charCodeAt(0).toString(16)}`.slice(-2)}`)
        .join('')
    );
    return JSON.parse(json);
  } catch {
    return null;
  }
}

export function isJwtExpired(token) {
  const payload = decodeJwtPayload(token);
  if (!payload || typeof payload.exp !== 'number') return true;
  return Date.now() >= payload.exp * 1000;
}

export function sanitizeInput(value) {
  return [...String(value ?? '')]
    .filter((ch) => {
      const code = ch.charCodeAt(0);
      return code >= 32 && code !== 127 && ch !== '<' && ch !== '>';
    })
    .join('')
    .trim();
}

export function isValidEcuadorId(value) {
  const digits = String(value || '').trim();
  if (!/^\d{10}(\d{3})?$/.test(digits)) return false;
  if (digits.length === 13) {
    const est = Number.parseInt(digits.slice(10), 10);
    return est >= 1 && est <= 999;
  }
  return true;
}

export function isValidPhone(value) {
  const digits = String(value || '').replace(/[\s\-()]/g, '');
  return /^\d{9,10}$/.test(digits);
}

export function formatCardNumber(raw) {
  const digits = String(raw || '')
    .replace(/\D/g, '')
    .slice(0, 16);
  return digits.replace(/(.{4})(?=.)/g, '$1 ');
}

export function formatCardExpiry(raw) {
  let digits = String(raw || '')
    .replace(/\D/g, '')
    .slice(0, 4);
  if (digits.length === 1 && Number(digits) > 1) {
    digits = `0${digits}`;
  }
  if (digits.length >= 2) {
    const mm = Number.parseInt(digits.slice(0, 2), 10);
    if (mm === 0) {
      digits = `01${digits.slice(2)}`;
    } else if (mm > 12) {
      digits = `12${digits.slice(2)}`;
    }
  }
  if (digits.length <= 2) {
    return digits;
  }
  return `${digits.slice(0, 2)}/${digits.slice(2, 4)}`;
}

export function formatCardCvv(raw) {
  return String(raw || '')
    .replace(/\D/g, '')
    .slice(0, 4);
}

export function formatCardHolder(raw) {
  return String(raw || '')
    .replace(/[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ' -]/g, '')
    .replace(/\s{2,}/g, ' ');
}

export function detectCardBrand(raw) {
  const digits = String(raw || '').replace(/\D/g, '');
  if (!digits) return '';
  if (/^4/.test(digits)) return 'Visa';
  if (/^(5[1-5]|2[2-7])/.test(digits)) return 'Mastercard';
  if (/^3[47]/.test(digits)) return 'Amex';
  return '';
}
