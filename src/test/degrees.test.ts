import { describe, expect, it } from "vitest";
import { DEGREES, degreeName, degreeSlugForLabel } from "@/data/degrees";

describe("degrees", () => {
  it("maps the paper builder's degree labels to real degree slugs", () => {
    expect(degreeSlugForLabel("BS in Data Science and Applications")).toBe("data-science-and-applications");
    expect(degreeSlugForLabel("BS in Electronic Systems")).toBe("electronic-systems");
    expect(degreeSlugForLabel("Management and Data Science")).toBe("management-and-data-science");
    expect(degreeSlugForLabel("Aeronautics and Space Technology")).toBe("aeronautics-and-space-technology");
  });

  it("falls back to Data Science for an unknown label", () => {
    expect(degreeSlugForLabel("")).toBe("data-science-and-applications");
  });

  it("names every degree by slug and nothing else", () => {
    for (const d of DEGREES) expect(degreeName(d.slug)).toBe(d.name);
    expect(degreeName("bs-in-data-science-and-applications")).toBeUndefined();
  });
});
