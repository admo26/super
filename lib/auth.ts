// The app allowlist comes only from the environment. There are deliberately
// no hardcoded fallback addresses: this repo is public, and real family
// addresses must not be committed to it. If the variable is unset or empty
// the allowlist is empty and everyone is denied (fail closed) -- set
// NEXT_PUBLIC_ALLOWED_AUTH_EMAILS in Vercel (and .env.local for local dev)
// to the comma-separated family account addresses before deploying.

let warnedAboutMissingAllowlist = false;

function parseAllowedEmails(value: string | undefined) {
  if (!value) return [];

  return value
    .split(",")
    .map((email) => email.trim().toLowerCase())
    .filter(Boolean);
}

export function getAllowedAuthEmails() {
  const allowed = parseAllowedEmails(process.env.NEXT_PUBLIC_ALLOWED_AUTH_EMAILS);

  if (allowed.length === 0 && !warnedAboutMissingAllowlist) {
    warnedAboutMissingAllowlist = true;
    console.error(
      "[auth] NEXT_PUBLIC_ALLOWED_AUTH_EMAILS is not set; denying all sign-ins. " +
        "Set it to the comma-separated family account addresses."
    );
  }

  return allowed;
}

export function isAllowedAuthEmail(email: string | null | undefined) {
  if (!email) return false;

  return getAllowedAuthEmails().includes(email.trim().toLowerCase());
}
