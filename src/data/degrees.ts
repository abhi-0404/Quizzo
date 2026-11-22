/**
 * The four IIT Madras online BS degrees, in the order the site shows them.
 *
 * Slugs match `public.degrees` (migration 20261119000000_multi_degree_catalog)
 * and are the first URL segment of every degree, course and exam page. Kept
 * client-side as well so the landing page and page titles render without a
 * round trip.
 */
export interface DegreeInfo {
  slug: string;
  name: string;
}

export const DATA_SCIENCE_SLUG = "data-science-and-applications";

export const DEGREES: DegreeInfo[] = [
  { slug: "data-science-and-applications", name: "Data Science and Applications" },
  { slug: "electronic-systems", name: "Electronic Systems" },
  { slug: "management-and-data-science", name: "Management and Data Science" },
  { slug: "aeronautics-and-space-technology", name: "Aeronautics and Space Technology" },
];

export const degreeName = (slug: string): string | undefined =>
  DEGREES.find((d) => d.slug === slug)?.name;

/**
 * Degree slug for a label from the paper builder's "Degree" picker
 * ("BS in Electronic Systems"). Falls back to Data Science.
 */
export function degreeSlugForLabel(label: string): string {
  const plain = label.replace(/^BS in /i, "").trim().toLowerCase();
  return DEGREES.find((d) => d.name.toLowerCase() === plain)?.slug ?? DEGREES[0].slug;
}
