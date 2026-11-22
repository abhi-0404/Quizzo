import { Link, useParams } from "react-router-dom";
import { useMemo, useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { listDegreeCourses, type CourseSummary } from "@/lib/pyq-read";
import { degreeName } from "@/data/degrees";
import { iconForCourse } from "@/data/course-icons";

import { ArrowLeft, ArrowRight, Moon, Sun } from "lucide-react";
import { useTheme } from "@/hooks/use-theme-transition";
import { StackedLogo } from "@/components/StackedLogo";
import { NavAuthArea } from "@/components/NavAuthArea";

type Level = "Foundation" | "Diploma" | "Degree";
type Exam = "Quiz 1" | "Quiz 2" | "End Term";

const LEVELS: Level[] = ["Foundation", "Diploma", "Degree"];

/** UI labels map onto the database enums. */
const LEVEL_KEY: Record<Level, CourseSummary["level"]> = {
  Foundation: "foundation",
  Diploma: "diploma",
  Degree: "degree",
};
const EXAM_KEY: Record<Exam, "quiz_1" | "quiz_2" | "end_term"> = {
  "Quiz 1": "quiz_1",
  "Quiz 2": "quiz_2",
  "End Term": "end_term",
};
const EXAMS: Exam[] = ["Quiz 1", "Quiz 2", "End Term"];

function Segmented<T extends string>(props: {
  options: readonly T[];
  value: T;
  onChange: (v: T) => void;
}) {
  const { options, value, onChange } = props;
  return (
    <div className="inline-flex items-center gap-1 rounded-full border border-border bg-card p-1">
      {options.map((opt) => {
        const active = opt === value;
        return (
          <button
            key={opt}
            onClick={() => onChange(opt)}
            className={
              "px-3.5 py-1.5 text-[12.5px] rounded-full transition-colors " +
              (active
                ? "bg-secondary text-foreground"
                : "text-muted-foreground hover:text-foreground")
            }
          >
            {opt}
          </button>
        );
      })}
    </div>
  );
}

const Degree = () => {
  const { slug = "" } = useParams();
  const { theme, setTheme } = useTheme();
  const name = degreeName(slug);

  const [level, setLevel] = useState<Level>("Foundation");
  const [exam, setExam] = useState<Exam>("Quiz 1");

  const { data: courses = [], isLoading, isError } = useQuery({
    queryKey: ["degree-courses", slug],
    queryFn: () => listDegreeCourses(slug),
    enabled: Boolean(name),
  });

  // Every course the degree lists at this level, in the official order, so a
  // student can see what exists even before its papers are added. Courses
  // with a paper for the selected exam can be opened; the rest say so.
  const examKey = EXAM_KEY[exam];
  const atLevel = useMemo(
    () => courses.filter((c) => c.level === LEVEL_KEY[level]),
    [courses, level]
  );
  const withPapers = atLevel.filter((c) => c.byExamType[examKey].papers > 0).length;

  return (
    <div className="min-h-screen bg-background text-foreground">
      <nav className="fixed top-0 z-50 w-full bg-background border-b border-border px-6">
        <div className="mx-auto flex h-[56px] max-w-[1200px] items-center justify-between">
          <Link to="/" className="flex items-center gap-2 -ml-0.5">
            <StackedLogo size={16} />
            <span className="text-[14px] font-bold text-foreground tracking-[0.08em] uppercase">QUIZZO</span>
          </Link>
          <div className="flex items-center gap-2">
            <button
              onClick={() => setTheme(theme === "dark" ? "light" : "dark")}
              className="relative h-8 w-8 flex items-center justify-center text-foreground/70 hover:text-foreground transition-colors"
              title="Toggle theme"
            >
              <Sun className="h-4 w-4 rotate-0 scale-100 transition-all dark:-rotate-90 dark:scale-0" />
              <Moon className="absolute h-4 w-4 rotate-90 scale-0 transition-all dark:rotate-0 dark:scale-100" />
            </button>
            <NavAuthArea />

          </div>
        </div>
      </nav>

      <section className="pt-[104px] pb-24 px-6">
        <div className="mx-auto max-w-[1200px]">
          {/* Breadcrumb */}
          <Link
            to="/"
            className="group inline-flex items-center gap-1.5 text-[12.5px] text-muted-foreground hover:text-foreground transition-colors"
          >
            <ArrowLeft className="h-3.5 w-3.5 transition-transform group-hover:-translate-x-0.5" />
            Back to Degrees
          </Link>

          {/* Title */}
          <h1 className="mt-6 text-[clamp(1.8rem,3.6vw,2.75rem)] font-[500] leading-[1.08] tracking-[-0.035em] text-foreground">
            {name ?? "Unknown degree"}
          </h1>
          <p className="mt-3 text-[13.5px] text-muted-foreground max-w-[560px]">
            Browse courses, pick a paper set, and practice against the real exam pattern.
          </p>

          {!name ? (
            <p className="mt-10 text-[13.5px] text-muted-foreground">
              There is no degree at this address.{" "}
              <Link to="/" className="underline underline-offset-4 hover:text-foreground">
                Pick a degree
              </Link>
              .
            </p>
          ) : (
            <>
              {/* Toggles */}
              <div className="mt-8 flex flex-wrap items-center gap-3">
                <Segmented<Level> options={LEVELS} value={level} onChange={setLevel} />
                <Segmented<Exam> options={EXAMS} value={exam} onChange={setExam} />
              </div>
              {!isLoading && atLevel.length > 0 && (
                <p className="mt-3 text-[12.5px] text-muted-foreground">
                  {withPapers} of {atLevel.length} {level} course{atLevel.length === 1 ? "" : "s"} have{" "}
                  {exam} papers
                </p>
              )}

              {isLoading && (
                <p className="mt-10 text-[13.5px] text-muted-foreground">Loading courses…</p>
              )}
              {!isLoading && isError && (
                <p className="mt-10 text-[13.5px] text-muted-foreground">
                  Courses could not be loaded. Check your connection and try again.
                </p>
              )}
              {!isLoading && !isError && atLevel.length === 0 && (
                <p className="mt-10 text-[13.5px] text-muted-foreground">
                  No {level} courses are listed for this degree yet.
                </p>
              )}

              {/* Grid */}
              <div className="mt-8 grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
                {atLevel.map((c) => {
                  const Icon = iconForCourse(c.slug);
                  const { papers, questions } = c.byExamType[examKey];
                  const available = papers > 0;
                  return (
                    <div
                      key={c.id}
                      className={
                        "group flex flex-col rounded-lg border border-border bg-card p-5 transition-colors " +
                        (available ? "hover:bg-secondary hover:border-foreground/20" : "")
                      }
                    >
                      <div className="flex items-start justify-between gap-3">
                        <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-md border border-border bg-background text-muted-foreground group-hover:text-foreground transition-colors">
                          <Icon className="h-4 w-4" />
                        </div>
                        <div className="flex flex-wrap justify-end gap-1.5">
                          {c.elective && (
                            <span className="rounded-full border border-border bg-background px-2.5 py-0.5 text-[10px] font-medium tracking-[0.08em] uppercase text-muted-foreground">
                              Elective
                            </span>
                          )}
                          <span className="rounded-full border border-border bg-background px-2.5 py-0.5 text-[10px] font-medium tracking-[0.08em] uppercase text-muted-foreground">
                            {c.code ?? level}
                          </span>
                        </div>
                      </div>

                      <h3 className="mt-5 text-[15px] font-semibold leading-snug text-foreground">
                        {c.name}
                      </h3>

                      <div className="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-[12px] text-muted-foreground">
                        {available ? (
                          <>
                            <span>{papers} Paper{papers === 1 ? "" : "s"} Available</span>
                            <span className="h-1 w-1 rounded-full bg-border" />
                            <span>{questions} Total Questions</span>
                          </>
                        ) : (
                          <span>No {exam} papers yet</span>
                        )}
                      </div>

                      <div className="mt-auto pt-5">
                        <div className="pt-4 border-t border-border">
                          {available ? (
                            <Link
                              to={`/${slug}/${c.slug}?exam=${encodeURIComponent(exam)}`}
                              className="group/btn inline-flex w-full min-h-[44px] items-center justify-between rounded-md border border-border bg-background px-3 py-2 text-[12.5px] text-foreground transition-colors hover:bg-muted hover:border-foreground/30"
                            >
                              Select Paper
                              <ArrowRight className="h-3.5 w-3.5 transition-transform group-hover/btn:translate-x-0.5" />
                            </Link>
                          ) : (
                            <span
                              aria-disabled="true"
                              className="inline-flex w-full min-h-[44px] items-center rounded-md border border-dashed border-border px-3 py-2 text-[12.5px] text-muted-foreground"
                            >
                              Papers coming soon
                            </span>
                          )}
                        </div>
                      </div>
                    </div>
                  );
                })}
              </div>
            </>
          )}
        </div>
      </section>
    </div>
  );
};

export default Degree;
