/** Default launch college — expand via `colleges` table for multi-campus. */
export const DEFAULT_COLLEGE_DOMAIN = "ccet.ac.in";
export const DEFAULT_COLLEGE_NAME =
  "Chandigarh College of Engineering and Technology";

export const DEPARTMENTS = [
  "Computer Science & Engineering",
  "Information Technology",
  "Electronics & Communication",
  "Mechanical Engineering",
  "Civil Engineering",
  "Electrical Engineering",
  "Applied Sciences",
  "Other",
] as const;

export const ACADEMIC_YEARS = [
  "1st Year",
  "2nd Year",
  "3rd Year",
  "4th Year",
  "Alumni",
] as const;

/** Interest catalog — used in profiles now; powers Interest Match in Phase 3. */
export const INTEREST_OPTIONS = [
  "Programming",
  "Artificial Intelligence",
  "Gaming",
  "Cricket",
  "Football",
  "Badminton",
  "Music",
  "Movies",
  "Travelling",
  "Photography",
  "Motorcycles",
  "Startups",
  "Entrepreneurship",
  "Reading",
  "Fitness",
  "Technology",
  "Robotics",
  "Hackathons",
  "Design",
] as const;

export type Department = (typeof DEPARTMENTS)[number];
export type AcademicYear = (typeof ACADEMIC_YEARS)[number];
export type Interest = (typeof INTEREST_OPTIONS)[number];
