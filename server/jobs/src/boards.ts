// The companies whose careers pages the jobs function reads, and the interest areas each one
// hires for (the first area is its main one). Area ids match the app's InterestCatalog.
//
// Adding a company:
//   Greenhouse: the NAME in boards.greenhouse.io/NAME
//   Lever:      the NAME in jobs.lever.co/NAME
//   Workday:    from a job link like https://TENANT.wd5.myworkdayjobs.com/SITE/job/...
//               use tenant TENANT, host "wd5" and site SITE.

export type Board =
  | { company: string; host: "greenhouse" | "lever" | "simplify"; board: string; areas: string[] }
  | { company: string; host: "workday"; board: string; wd: string; site: string; areas: string[] };

export const boards: Board[] = [
  // The Simplify / Pitt CSC lists on GitHub (github.com/SimplifyJobs): thousands of internships and
  // new grad roles from many companies, updated daily, including Google, Apple and Goldman Sachs.
  // They cover software, AI and data, hardware, product and quant roles. "company" is just a label
  // here; each role keeps its own company.
  { company: "Simplify internships list", host: "simplify", board: "Summer2027-Internships", areas: ["software", "data", "electrical", "product", "finance"] },
  { company: "Simplify new grad list", host: "simplify", board: "New-Grad-Positions", areas: ["software", "data", "electrical", "product", "finance"] },
  { company: "SpaceX", host: "greenhouse", board: "spacex", areas: ["aerospace", "mechanical", "electrical", "software", "materials"] },
  { company: "Rocket Lab", host: "greenhouse", board: "rocketlab", areas: ["aerospace", "mechanical", "electrical", "operations"] },
  { company: "Astranis", host: "greenhouse", board: "astranis", areas: ["aerospace", "electrical", "software"] },
  { company: "Anduril", host: "greenhouse", board: "andurilindustries", areas: ["robotics", "aerospace", "software", "electrical", "mechanical"] },
  { company: "Divergent", host: "greenhouse", board: "divergent", areas: ["mechanical", "materials", "aerospace"] },
  { company: "Formlabs", host: "greenhouse", board: "formlabs", areas: ["mechanical", "materials", "chemical", "software"] },
  { company: "Waymo", host: "greenhouse", board: "waymo", areas: ["robotics", "software", "data"] },
  { company: "Zoox", host: "lever", board: "zoox", areas: ["robotics", "software", "mechanical", "electrical"] },
  { company: "Samsara", host: "greenhouse", board: "samsara", areas: ["electrical", "software", "sales"] },
  { company: "Verkada", host: "greenhouse", board: "verkada", areas: ["electrical", "software", "sales"] },
  { company: "Neuralink", host: "greenhouse", board: "neuralink", areas: ["biomedical", "robotics", "electrical", "software"] },
  { company: "Ginkgo Bioworks", host: "greenhouse", board: "ginkgobioworks", areas: ["biomedical", "chemical"] },
  { company: "Fervo Energy", host: "greenhouse", board: "fervoenergy", areas: ["energy", "civil", "mechanical"] },
  { company: "Antora Energy", host: "greenhouse", board: "antora", areas: ["energy", "materials", "mechanical"] },
  { company: "ChargePoint", host: "greenhouse", board: "chargepoint", areas: ["energy", "electrical", "software"] },
  { company: "Palantir", host: "lever", board: "palantir", areas: ["software", "data", "cybersecurity", "consulting"] },
  { company: "Databricks", host: "greenhouse", board: "databricks", areas: ["data", "software", "sales"] },
  { company: "Scale AI", host: "greenhouse", board: "scaleai", areas: ["data", "software", "operations"] },
  { company: "Cloudflare", host: "greenhouse", board: "cloudflare", areas: ["cybersecurity", "software"] },
  { company: "Rubrik", host: "greenhouse", board: "rubrik", areas: ["cybersecurity", "software", "sales"] },
  { company: "MongoDB", host: "greenhouse", board: "mongodb", areas: ["software", "data", "sales"] },
  { company: "Figma", host: "greenhouse", board: "figma", areas: ["software", "product", "marketing"] },
  { company: "Pinterest", host: "greenhouse", board: "pinterest", areas: ["software", "data", "marketing", "product"] },
  { company: "Airbnb", host: "greenhouse", board: "airbnb", areas: ["software", "product", "data"] },
  { company: "Duolingo", host: "greenhouse", board: "duolingo", areas: ["software", "product", "marketing"] },
  { company: "Lyft", host: "greenhouse", board: "lyft", areas: ["software", "data", "operations", "product"] },
  { company: "DoorDash", host: "greenhouse", board: "doordashusa", areas: ["operations", "software", "analytics", "product"] },
  { company: "HubSpot", host: "greenhouse", board: "hubspotjobs", areas: ["marketing", "sales", "software"] },
  { company: "Klaviyo", host: "greenhouse", board: "klaviyo", areas: ["marketing", "sales", "software"] },
  { company: "Toast", host: "greenhouse", board: "toast", areas: ["sales", "operations", "software"] },
  { company: "Stripe", host: "greenhouse", board: "stripe", areas: ["software", "finance", "product", "operations", "sales"] },
  { company: "Coinbase", host: "greenhouse", board: "coinbase", areas: ["finance", "software", "cybersecurity"] },
  { company: "Brex", host: "greenhouse", board: "brex", areas: ["finance", "product", "operations", "software"] },
  { company: "Gusto", host: "greenhouse", board: "gusto", areas: ["product", "sales", "operations", "software"] },
  { company: "Robinhood", host: "greenhouse", board: "robinhood", areas: ["finance", "software"] },
  { company: "Affirm", host: "greenhouse", board: "affirm", areas: ["finance", "software", "analytics"] },
  { company: "Point72", host: "greenhouse", board: "point72", areas: ["finance", "data", "analytics"] },
  { company: "IMC Trading", host: "greenhouse", board: "imc", areas: ["finance", "software", "data"] },
  { company: "Jump Trading", host: "greenhouse", board: "jumptrading", areas: ["finance", "software", "data"] },
  { company: "Tower Research", host: "greenhouse", board: "towerresearchcapital", areas: ["finance", "software", "data"] },
  { company: "Virtu Financial", host: "greenhouse", board: "virtu", areas: ["finance", "software"] },
  // Health, design, games, media, education and social impact
  { company: "Oscar Health", host: "greenhouse", board: "oscar", areas: ["healthtech", "software", "data"] },
  { company: "Flatiron Health", host: "greenhouse", board: "flatironhealth", areas: ["healthtech", "data", "software"] },
  { company: "Zocdoc", host: "greenhouse", board: "zocdoc", areas: ["healthtech", "software", "product"] },
  { company: "IDEO", host: "greenhouse", board: "ideo", areas: ["uxdesign", "graphic", "product"] },
  { company: "Riot Games", host: "greenhouse", board: "riotgames", areas: ["gamedesign", "software", "film"] },
  { company: "Epic Games", host: "greenhouse", board: "epicgames", areas: ["gamedesign", "software", "film"] },
  { company: "Roblox", host: "greenhouse", board: "roblox", areas: ["gamedesign", "software", "data"] },
  { company: "Axios", host: "greenhouse", board: "axios", areas: ["journalism", "writing", "content"] },
  { company: "Vox Media", host: "greenhouse", board: "voxmedia", areas: ["journalism", "content", "film"] },
  { company: "ProPublica", host: "greenhouse", board: "propublica", areas: ["journalism", "writing"] },
  { company: "Coursera", host: "greenhouse", board: "coursera", areas: ["edtech", "software", "product"] },
  { company: "Khan Academy", host: "greenhouse", board: "khanacademy", areas: ["edtech", "teaching", "software"] },
  { company: "ACLU", host: "greenhouse", board: "acluinternships", areas: ["law", "socialjustice", "policy"] },
  { company: "Wikimedia Foundation", host: "greenhouse", board: "wikimedia", areas: ["nonprofit", "software", "community"] },
  // Big companies on Workday
  { company: "NVIDIA", host: "workday", board: "nvidia", wd: "wd5", site: "NVIDIAExternalCareerSite", areas: ["electrical", "software", "data"] },
  { company: "Intel", host: "workday", board: "intel", wd: "wd1", site: "External", areas: ["electrical", "materials", "software"] },
  { company: "Adobe", host: "workday", board: "adobe", wd: "wd5", site: "external_experienced", areas: ["software", "product", "marketing"] },
  { company: "Salesforce", host: "workday", board: "salesforce", wd: "wd12", site: "External_Career_Site", areas: ["software", "sales", "marketing", "product"] },
  { company: "AT&T", host: "workday", board: "att", wd: "wd1", site: "ATTGeneral", areas: ["software", "sales", "electrical"] },
  { company: "Boeing", host: "workday", board: "boeing", wd: "wd1", site: "EXTERNAL_CAREERS", areas: ["aerospace", "mechanical", "software"] },
  { company: "Northrop Grumman", host: "workday", board: "ngc", wd: "wd1", site: "Northrop_Grumman_External_Site", areas: ["aerospace", "electrical", "software"] },
  { company: "GE Aerospace", host: "workday", board: "geaerospace", wd: "wd5", site: "GE_ExternalSite", areas: ["aerospace", "mechanical", "materials"] },
  { company: "GE Vernova", host: "workday", board: "gevernova", wd: "wd5", site: "Vernova_ExternalSite", areas: ["energy", "electrical", "mechanical"] },
  { company: "Chevron", host: "workday", board: "chevron", wd: "wd5", site: "jobs", areas: ["energy", "chemical", "mechanical"] },
  { company: "Medtronic", host: "workday", board: "medtronic", wd: "wd1", site: "MedtronicCareers", areas: ["biomedical", "mechanical", "electrical"] },
  { company: "Stryker", host: "workday", board: "stryker", wd: "wd1", site: "StrykerCareers", areas: ["biomedical", "mechanical"] },
  { company: "Johnson & Johnson", host: "workday", board: "jj", wd: "wd5", site: "JJ", areas: ["biomedical", "chemical"] },
  { company: "Amgen", host: "workday", board: "amgen", wd: "wd1", site: "Careers", areas: ["biomedical", "chemical"] },
  { company: "Pfizer", host: "workday", board: "pfizer", wd: "wd1", site: "PfizerCareers", areas: ["biomedical", "chemical"] },
  { company: "Gilead", host: "workday", board: "gilead", wd: "wd1", site: "gileadcareers", areas: ["biomedical", "chemical"] },
  { company: "Dow", host: "workday", board: "dow", wd: "wd1", site: "ExternalCareers", areas: ["chemical", "materials", "operations"] },
  { company: "3M", host: "workday", board: "3m", wd: "wd1", site: "Search", areas: ["materials", "chemical", "mechanical"] },
  { company: "Clorox", host: "workday", board: "clorox", wd: "wd1", site: "Clorox", areas: ["marketing", "finance", "operations", "product"] },
  { company: "Procter & Gamble", host: "workday", board: "pg", wd: "wd5", site: "1000", areas: ["marketing", "operations", "chemical"] },
  { company: "Nike", host: "workday", board: "nike", wd: "wd1", site: "nke", areas: ["marketing", "product", "operations"] },
  { company: "Target", host: "workday", board: "target", wd: "wd5", site: "targetcareers", areas: ["operations", "marketing", "analytics"] },
  { company: "Accenture", host: "workday", board: "accenture", wd: "wd103", site: "AccentureCareers", areas: ["consulting", "software", "analytics"] },
  { company: "PwC", host: "workday", board: "pwc", wd: "wd3", site: "US_Entry_Level_Careers", areas: ["accounting", "consulting"] },
  { company: "Capital One", host: "workday", board: "capitalone", wd: "wd12", site: "Capital_One", areas: ["finance", "analytics", "software"] },
  { company: "Morgan Stanley", host: "workday", board: "ms", wd: "wd5", site: "External", areas: ["finance", "analytics"] },
  { company: "BlackRock", host: "workday", board: "blackrock", wd: "wd1", site: "BlackRock_Professional", areas: ["finance", "analytics"] },
  { company: "Mastercard", host: "workday", board: "mastercard", wd: "wd1", site: "CorporateCareers", areas: ["finance", "software", "analytics"] },
  { company: "State Street", host: "workday", board: "statestreet", wd: "wd1", site: "Global", areas: ["finance", "software"] },
];

/** A stable key for a board, used in the database. */
export const boardKey = (b: Board) => `${b.host}:${b.board}`;
