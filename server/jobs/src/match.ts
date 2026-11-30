// Which postings are student roles, which interest areas they match, and whether they're in the US.
// Area ids match the app's InterestCatalog (ios/CareerPilot/Interests/InterestCatalog.swift).

/** Lowercase words in a title. "Co-op" counts as "co-op", "co" and "op". */
export function words(text: string): Set<string> {
  const found = new Set<string>();
  for (const word of text.toLowerCase().split(/[^\p{L}\p{N}-]+/u)) {
    if (!word) continue;
    found.add(word);
    if (word.includes("-")) for (const part of word.split("-")) if (part) found.add(part);
  }
  return found;
}

/** Phrases (with a space or &) match anywhere; single words match whole words only. */
function has(keyword: string, found: Set<string>, text: string): boolean {
  return keyword.includes(" ") || keyword.includes("&") ? text.includes(keyword) : found.has(keyword);
}

// MARK: Student roles

const studentWords = ["intern", "interns", "internship", "co-op", "coop", "apprentice", "apprenticeship",
  "fellow", "fellowship", "graduate", "graduates", "grad", "university", "campus", "entry",
  // MBA and early-career programs: post-MBA and pre-MBA ("post-mba" also counts as "mba"), rotations, trainees.
  "mba", "rotational", "trainee",
  // Every graduate level: master's, PhD, postdocs and research residencies.
  "phd", "postdoc", "postdoctoral", "doctoral", "residency", "masters"];
const studentPhrases = ["ph.d", "master's", "new grad", "early career", "entry level", "entry-level", "recent graduate",
  "summer analyst", "summer associate", "associate product manager", "associate brand manager",
  "leadership development", "development program", "rotation program", "analyst program",
  "graduate program", "early talent"];
/** Senior roles. They're left out unless the title clearly says it's for students or MBAs. */
const seniorWords = ["senior", "sr", "staff", "principal", "director", "head", "lead"];
/** Recruiter jobs that mention universities: always left out. */
const recruiterWords = ["recruiter", "recruiting", "recruitment"];
/** A clear student signal, which wins over "senior": "Senior Brand Manager MBA Internship" (P&G). */
const clearlyStudent = /\bintern(s|ship)?\b|\bmba\b|new grad|\bgraduates\b|early career|early talent|\brotational\b/;

export function isStudentRole(title: string): boolean {
  const text = title.toLowerCase();
  const found = words(text);
  if (recruiterWords.some((w) => found.has(w))) return false;
  if (seniorWords.some((w) => found.has(w)) && !clearlyStudent.test(text)) return false;
  return studentWords.some((w) => found.has(w)) || studentPhrases.some((p) => text.includes(p));
}

// MARK: Areas

/** Words in a job title that point to each area. */
export const titleWords: Record<string, string[]> = {
  // STEM
  aerospace: ["aerospace", "propulsion", "avionics", "gnc", "guidance", "flight", "spacecraft", "launch",
    "satellite", "rocket", "starship", "starlink", "turbomachinery", "combustion", "fluid", "fluids"],
  mechanical: ["mechanical", "manufacturing", "machining", "mechanical design", "product design engineer", "production engineer",
    "fabrication", "welder", "welding", "quality engineer", "quality engineering"],
  electrical: ["electrical", "hardware", "fpga", "rf", "antenna", "embedded", "asic", "firmware", "silicon",
    "pcb", "pcba", "power electronics", "analog", "circuit", "semiconductor"],
  software: ["software", "swe", "backend", "frontend", "full stack", "fullstack", "ios", "android",
    "developer", "infrastructure", "platform engineer", "web"],
  data: ["data", "machine learning", "ml", "ai", "research scientist", "research engineer", "quantitative research"],
  biomedical: ["biomedical", "bioengineering", "clinical", "medical", "biology", "biological", "neural",
    "neuroscience", "bioinformatics", "biotech", "pharmaceutical", "pharmacology", "regulatory affairs"],
  civil: ["civil", "structural", "construction", "geotechnical", "drilling", "facilities"],
  robotics: ["robotics", "robot", "autonomy", "autonomous", "controls", "perception", "motion planning", "simulation"],
  chemical: ["chemical", "chemistry", "chemist", "process engineer", "battery", "electrochemistry", "formulation"],
  materials: ["materials", "metallurgy", "metallurgical", "composites", "polymer"],
  cybersecurity: ["security", "cybersecurity", "offensive", "threat"],
  energy: ["energy", "power systems", "grid", "battery", "geothermal", "thermal", "charging", "solar", "renewable"],
  // Business
  product: ["product manager", "product management", "apm", "product operations", "product designer"],
  consulting: ["consultant", "consulting", "strategy", "deployment strategist", "forward deployed", "advisory"],
  finance: ["finance", "financial", "trading", "trader", "quant", "quantitative", "investment", "fp&a", "treasury",
    "banking", "wealth", "asset management"],
  marketing: ["marketing", "brand", "growth", "content", "communications", "social media"],
  operations: ["operations", "supply chain", "logistics", "procurement", "sourcing", "planning"],
  startups: ["generalist", "chief of staff", "founder", "business operations", "bizops"],
  vc: ["venture", "corporate development", "investments"],
  accounting: ["accounting", "accountant", "audit", "assurance", "tax"],
  sales: ["sales", "account executive", "account manager", "business development", "partnerships",
    "solutions engineer", "customer success"],
  analytics: ["analyst", "analytics", "insights", "business intelligence"],
  // Health & Medicine
  medicine: ["medical", "clinical", "physician", "patient", "hospital", "clinic", "pre-med", "healthcare", "health care"],
  publichealth: ["public health", "epidemiology", "epidemiologist", "health policy", "population health", "community health"],
  healthtech: ["health tech", "digital health", "health informatics", "telehealth", "healthcare technology", "medtech"],
  pharma: ["pharmaceutical", "pharma", "biotech", "biotechnology", "drug", "pharmacology", "regulatory affairs", "clinical trial"],
  mentalhealth: ["mental health", "psychology", "psychologist", "behavioral health", "counseling", "counselor", "therapist"],
  nursing: ["nurse", "nursing", "rn", "patient care"],
  globalhealth: ["global health"],
  // Design & Arts
  uxdesign: ["ux", "ui", "user experience", "product design", "product designer", "interaction design", "user research", "designer"],
  graphic: ["graphic design", "graphic designer", "visual design", "visual designer", "brand design", "illustrator", "illustration", "motion design", "motion graphics"],
  architecture: ["architectural", "interior design", "urban design", "landscape architecture", "architecture firm"],
  film: ["film", "video", "videographer", "production assistant", "post-production", "cinematography", "documentary", "animation", "animator"],
  music: ["music", "audio", "sound design", "recording"],
  gamedesign: ["game design", "game designer", "gameplay", "level design", "games", "gaming"],
  fashion: ["fashion", "apparel", "merchandising", "merchandiser", "textile", "footwear", "retail"],
  // Media & Writing
  journalism: ["journalism", "journalist", "reporter", "newsroom", "editorial", "news", "fact-check", "fact checker"],
  pr: ["public relations", "pr", "communications", "comms", "press", "media relations"],
  content: ["content creator", "social media", "video producer", "community manager", "creator", "content"],
  writing: ["writer", "writing", "copywriter", "copywriting", "publishing", "editor"],
  // Law, Policy & Government
  law: ["legal", "law", "paralegal", "attorney", "counsel", "compliance", "litigation", "law clerk"],
  policy: ["policy", "public policy", "government affairs", "regulatory", "legislative", "advocacy"],
  government: ["government", "federal", "public sector", "public service", "civic", "municipal"],
  international: ["international affairs", "international relations", "foreign policy", "diplomacy", "global affairs"],
  urban: ["urban planning", "urban planner", "city planning", "transportation planning", "housing"],
  // Education & Research
  teaching: ["teacher", "teaching", "tutor", "tutoring", "instructor", "classroom", "curriculum"],
  edtech: ["edtech", "education technology", "instructional design", "learning experience", "education"],
  research: ["research assistant", "research associate", "lab assistant", "laboratory", "undergraduate research", "research intern"],
  youth: ["youth", "camp counselor", "after-school", "after school", "mentor", "mentoring", "student services"],
  // Social Impact
  nonprofit: ["nonprofit", "non-profit", "ngo", "fundraising", "philanthropy", "grant", "development associate"],
  socialjustice: ["social justice", "human rights", "civil rights", "equity", "dei", "diversity", "inclusion"],
  sustainability: ["sustainability", "climate", "environmental", "esg", "conservation", "carbon", "decarbonization"],
  community: ["community organizing", "community outreach", "community engagement", "outreach", "volunteer"],
};

const scienceWords = ["engineer", "engineering", "technician", "scientist", "research", "researcher"];

/**
 * Every area a title matches. When it names no area but is clearly an engineering or science
 * role ("Systems Engineering Intern" at SpaceX), it gets the company's main area.
 */
export function areasFor(title: string, mainArea: string | undefined): string[] {
  const text = title.toLowerCase();
  const found = words(text);
  const hits = Object.entries(titleWords)
    .filter(([, list]) => list.some((k) => has(k, found, text)))
    .map(([area]) => area);
  if (hits.length === 0 && mainArea && scienceWords.some((w) => found.has(w))) return [mainArea];
  return hits;
}

// MARK: US locations

const states = new Set(("AL AK AZ AR CA CO CT DE FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE NV NH " +
  "NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY DC").split(" "));
const usNames = ["united states", "usa", "u.s.", "remote, us", "remote - us", "north america", "california",
  "new york", "texas", "washington", "massachusetts", "colorado", "florida", "illinois", "virginia",
  "pennsylvania", "minnesota", "michigan", "ohio", "georgia", "new jersey", "north carolina", "arizona",
  "san francisco", "seattle", "boston", "chicago", "austin", "los angeles", "palo alto", "mountain view",
  "menlo park", "san jose", "san mateo", "denver", "atlanta", "miami"];

/** A rough check, so the app can hide roles abroad. */
export function isInUS(location: string): boolean {
  const lower = location.toLowerCase();
  if (usNames.some((n) => lower.includes(n))) return true;
  // "Hawthorne, CA", "USA - El Segundo, CA", "US, Minnesota, Maplewood"
  const codes = location.split(/[^A-Za-z]+/);
  return codes.some((c) => c === "US" || (c.length === 2 && states.has(c)));
}

// MARK: Filters the app offers: type, term and degree

export type Kind = "internship" | "newgrad" | "coop" | "other";

/** Internship, new grad, co-op, or other (apprenticeships, fellowships). */
export function kindFor(title: string, listKind?: Kind): Kind {
  const text = title.toLowerCase();
  if (/\bco-?op\b/.test(text)) return "coop";
  if (/\bintern(s|ship)?\b|summer (analyst|associate)/.test(text)) return "internship";
  if (/new grad|\bgraduates?\b|\bgrad\b|entry[- ]level|\bentry\b|early career|early talent|university|campus|recent grad/.test(text)) return "newgrad";
  // Full-time roles for graduating MBAs and early-career programs are for people finishing school.
  if (/\bph\.?d\b|\bdoctoral\b|\bmaster'?s\b/.test(text)) return "newgrad";
  if (/\bpostdoc|\bresidency\b/.test(text)) return "other";
  if (/\bmba\b|associate (product|brand) manager|rotational|rotation program|development program|analyst program|graduate program|trainee/.test(text)) return "newgrad";
  return listKind ?? "other";
}

/** Terms named in a title, like "Summer 2027" from "Software Intern (Summer '27)". */
export function termsFor(title: string): string[] {
  const found = new Set<string>();
  for (const m of title.matchAll(/\b(summer|fall|autumn|spring|winter)\s*(?:of\s*)?'?(20\d\d|\d\d)\b/gi)) {
    const season = m[1].toLowerCase() === "autumn" ? "Fall" : m[1][0].toUpperCase() + m[1].slice(1).toLowerCase();
    const year = m[2].length === 2 ? `20${m[2]}` : m[2];
    found.add(`${season} ${year}`);
  }
  return [...found];
}

export type Degree = "bachelors" | "masters" | "phd" | "mba";

/** Degrees a title asks for. Empty means it doesn't say. */
export function degreesFor(title: string): Degree[] {
  const text = title.toLowerCase();
  const found: Degree[] = [];
  if (/\b(bachelor'?s?|bs|b\.s\.|ba|undergrad(uate)?)\b/.test(text)) found.push("bachelors");
  if (/\b(master'?s?|ms|m\.s\.|msc|meng)\b/.test(text)) found.push("masters");
  if (/\bph\.?\s?d\.?\b|\bdoctoral\b/.test(text)) found.push("phd");
  if (/\bmba\b/.test(text)) found.push("mba");
  return found;
}

// MARK: Apply-by date

const monthNames = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];
const deadlineWords = /(apply by|application deadline|deadline to apply|applications? (?:will )?(?:close|are due|is due|due)|accepting applications (?:until|through)|apply before|submit (?:your )?application by)/i;

/**
 * The deadline a posting's text gives, like "Apply by March 1, 2027" or "Application deadline:
 * 1/15/2027". A date without a year is the next one after the posting date. Null if none.
 */
export function applyByFrom(text: string, posted: Date | null, now = new Date()): Date | null {
  const match = deadlineWords.exec(text);
  if (!match) return null;
  const after = text.slice(match.index + match[0].length, match.index + match[0].length + 60).toLowerCase();
  let year: number | undefined, month: number | undefined, day: number | undefined;
  let m = after.match(/\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+(\d{1,2})(?!\d)(?:st|nd|rd|th)?(?:,?\s+(20\d\d))?/);
  if (m) { month = monthNames.indexOf(m[1]); day = Number(m[2]); year = m[3] ? Number(m[3]) : undefined; }
  if (month === undefined && (m = after.match(/\b(\d{1,2})(?:st|nd|rd|th)?\s+(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?(?:,?\s+(20\d\d))?/))) {
    day = Number(m[1]); month = monthNames.indexOf(m[2]); year = m[3] ? Number(m[3]) : undefined;
  }
  if (month === undefined && (m = after.match(/\b(20\d\d)-(\d{1,2})-(\d{1,2})\b/))) {
    year = Number(m[1]); month = Number(m[2]) - 1; day = Number(m[3]);
  }
  if (month === undefined && (m = after.match(/\b(\d{1,2})\/(\d{1,2})\/(20\d\d|\d\d)\b/))) {
    month = Number(m[1]) - 1; day = Number(m[2]); year = m[3].length === 2 ? 2000 + Number(m[3]) : Number(m[3]);
  }
  if (month === undefined || day === undefined || month < 0 || month > 11 || day < 1 || day > 31) return null;
  const from = posted ?? now;
  if (year === undefined) {
    year = from.getUTCFullYear();
    // No year: the next time that date comes after the posting date.
    if (Date.UTC(year, month, day, 23, 59) < from.getTime()) year += 1;
  }
  const date = new Date(Date.UTC(year, month, day, 23, 59));
  // A deadline more than 18 months away is more likely a start date read wrongly.
  if (date.getTime() - from.getTime() > 548 * 24 * 3600 * 1000) return null;
  return date;
}

/** Plain text from a careers page's HTML, for reading deadlines. */
export function plainText(html: string): string {
  return html
    .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&nbsp;/g, " ").replace(/&amp;/g, "&")
    .replace(/<[^>]*>/g, " ").replace(/\s+/g, " ");
}
