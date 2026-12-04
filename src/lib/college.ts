import { DEFAULT_COLLEGE_DOMAIN } from "@/lib/constants";

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function emailDomain(email: string): string | null {
  const normalized = normalizeEmail(email);
  const at = normalized.lastIndexOf("@");
  if (at <= 0 || at === normalized.length - 1) return null;
  return normalized.slice(at + 1);
}

/** Client-side gate; DB trigger also rejects unknown domains. */
export function isAllowedCollegeEmail(
  email: string,
  allowedDomain: string = DEFAULT_COLLEGE_DOMAIN,
): boolean {
  const domain = emailDomain(email);
  return domain === allowedDomain.toLowerCase();
}

export function collegeEmailError(
  email: string,
  allowedDomain: string = DEFAULT_COLLEGE_DOMAIN,
): string | null {
  if (!email.trim()) return "College email is required.";
  if (!isAllowedCollegeEmail(email, allowedDomain)) {
    return `Use your official @${allowedDomain} email address.`;
  }
  return null;
}
