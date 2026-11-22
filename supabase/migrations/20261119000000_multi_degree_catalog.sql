-- Multi-degree catalog: the four IIT Madras online BS degrees and the courses
-- each one lists, so the degree browser works for every degree, not only Data
-- Science.
--
-- Sources (fetched 2026-11-19):
--   https://study.iitm.ac.in/ds/academics.html  Data Science and Applications
--   https://study.iitm.ac.in/es/academics.html  Electronic Systems
--   https://study.iitm.ac.in/mg/academics.html  Management and Data Science
--   https://study.iitm.ac.in/ae/academics.html  Aeronautics and Space Technology
--
-- Shape:
--   * A course can belong to several degrees (English I, Python, DBMS are taught
--     to more than one cohort), so membership is its own table, degree_courses.
--   * The level lives on the membership, not only on the course: Python is a
--     Foundation course in Data Science but a Diploma course in Electronic Systems.
--   * The official code lives on the membership too, because the same course is
--     listed under a different code per degree (ES shows "CS2001" for DBMS, DS
--     shows "BSCS2001"; ES lists English I as "HS1101", DS as "BSHS1001").
--     Codes are stored exactly as each official page prints them.
--   * Courses are shared across degrees when the official code matches (ignoring
--     the "BS" prefix ES omits), or when the title is identical and the course
--     is plainly the same one (English I/II, DS electives ES offers as open
--     electives). Same title with a different code and level (Management's
--     Corporate Finance BSMS2205 vs Data Science's BSMS3034) is a separate course.
--   * Left out: project-only components (codes ending in P, x999), labs and
--     apprenticeships (x9xx codes: no proctored quiz), PG diploma / MTech tiers,
--     and Aeronautics electives (the page lists only baskets, no courses).
--
-- Existing course slugs never change (routes and papers depend on them); names
-- of the Data Science courses are updated to their official titles. Safe to
-- re-run.

-- Tables ----------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.degrees (
  slug text PRIMARY KEY,
  name text NOT NULL,
  position integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.degree_courses (
  degree_slug text NOT NULL REFERENCES public.degrees(slug) ON DELETE CASCADE ON UPDATE CASCADE,
  course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  level public.course_level NOT NULL,
  -- Official course code as this degree's page prints it; null when not listed.
  code text,
  elective boolean NOT NULL DEFAULT false,
  -- Order within the degree, as the official page lists it.
  position integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (degree_slug, course_id)
);

CREATE INDEX IF NOT EXISTS idx_degree_courses_course_id ON public.degree_courses(course_id);

ALTER TABLE public.degrees        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.degree_courses ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Degrees are publicly readable" ON public.degrees;
CREATE POLICY "Degrees are publicly readable" ON public.degrees
  FOR SELECT USING (true);
DROP POLICY IF EXISTS "Admins can manage degrees" ON public.degrees;
CREATE POLICY "Admins can manage degrees" ON public.degrees
  FOR ALL TO authenticated USING (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Degree courses are publicly readable" ON public.degree_courses;
CREATE POLICY "Degree courses are publicly readable" ON public.degree_courses
  FOR SELECT USING (true);
DROP POLICY IF EXISTS "Admins can manage degree courses" ON public.degree_courses;
CREATE POLICY "Admins can manage degree courses" ON public.degree_courses
  FOR ALL TO authenticated USING (public.has_role(auth.uid(), 'admin'));

GRANT SELECT ON public.degrees, public.degree_courses TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.degrees, public.degree_courses TO authenticated;
GRANT ALL ON public.degrees, public.degree_courses TO service_role;

INSERT INTO public.degrees (slug, name, position) VALUES
  ('data-science-and-applications',    'Data Science and Applications',    1),
  ('electronic-systems',               'Electronic Systems',               2),
  ('management-and-data-science',      'Management and Data Science',      3),
  ('aeronautics-and-space-technology', 'Aeronautics and Space Technology', 4)
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name, position = EXCLUDED.position;

-- Every course that already has a paper keeps showing up: until now the
-- browser only had Data Science, so that is where they all belong. This runs
-- before the catalog below, which then sets the official level and code for
-- the ones it lists. Courses with no paper and no official listing (old seed
-- rows such as "Big Data Analytics") stay out of the browser.
INSERT INTO public.degree_courses (degree_slug, course_id, level, position)
SELECT 'data-science-and-applications', c.id, c.level, 1000
FROM public.courses c
WHERE EXISTS (SELECT 1 FROM public.papers p WHERE p.course_id = c.id)
  AND NOT EXISTS (SELECT 1 FROM public.degree_courses dc WHERE dc.course_id = c.id)
ON CONFLICT (degree_slug, course_id) DO NOTHING;

-- Official catalog --------------------------------------------------------------
DROP TABLE IF EXISTS pg_temp.catalog;
CREATE TEMP TABLE catalog (
  degree   text NOT NULL,
  position integer NOT NULL,
  code     text,
  slug     text NOT NULL,
  title    text NOT NULL,
  level    public.course_level NOT NULL,
  elective boolean NOT NULL
);

INSERT INTO catalog (degree, position, code, slug, title, level, elective) VALUES
  -- BS in Data Science and Applications -----------------------------------------
  ('data-science-and-applications',  1, 'BSMA1001', 'mathematics-i',                                   'Mathematics for Data Science I',                          'foundation', false),
  ('data-science-and-applications',  2, 'BSMA1002', 'statistics-i',                                    'Statistics for Data Science I',                           'foundation', false),
  ('data-science-and-applications',  3, 'BSCS1001', 'computational-thinking',                          'Computational Thinking',                                  'foundation', false),
  ('data-science-and-applications',  4, 'BSHS1001', 'english-i',                                       'English I',                                               'foundation', false),
  ('data-science-and-applications',  5, 'BSMA1003', 'mathematics-ii',                                  'Mathematics for Data Science II',                         'foundation', false),
  ('data-science-and-applications',  6, 'BSMA1004', 'statistics-ii',                                   'Statistics for Data Science II',                          'foundation', false),
  ('data-science-and-applications',  7, 'BSCS1002', 'programming-in-python',                           'Programming in Python',                                   'foundation', false),
  ('data-science-and-applications',  8, 'BSHS1002', 'english-ii',                                      'English II',                                              'foundation', false),
  ('data-science-and-applications',  9, 'BSCS2001', 'database-management-systems',                     'Database Management Systems',                             'diploma',    false),
  ('data-science-and-applications', 10, 'BSCS2002', 'data-structures-and-algorithms',                  'Programming, Data Structures and Algorithms using Python','diploma',    false),
  ('data-science-and-applications', 11, 'BSCS2003', 'modern-application-development-i',                'Modern Application Development I',                        'diploma',    false),
  ('data-science-and-applications', 12, 'BSCS2005', 'programming-in-java',                             'Programming Concepts using Java',                         'diploma',    false),
  ('data-science-and-applications', 13, 'BSCS2006', 'modern-application-development-ii',               'Modern Application Development II',                       'diploma',    false),
  ('data-science-and-applications', 14, 'BSSE2001', 'system-commands',                                 'System Commands',                                         'diploma',    false),
  ('data-science-and-applications', 15, 'BSCS2004', 'machine-learning-foundations',                    'Machine Learning Foundations',                            'diploma',    false),
  ('data-science-and-applications', 16, 'BSMS2001', 'business-data-management',                        'Business Data Management',                                'diploma',    false),
  ('data-science-and-applications', 17, 'BSCS2007', 'machine-learning-techniques',                     'Machine Learning Techniques',                             'diploma',    false),
  ('data-science-and-applications', 18, 'BSCS2008', 'machine-learning-practice',                       'Machine Learning Practice',                               'diploma',    false),
  ('data-science-and-applications', 19, 'BSSE2002', 'tools-in-data-science',                           'Tools in Data Science',                                   'diploma',    false),
  ('data-science-and-applications', 20, 'BSMS2002', 'business-analytics',                              'Business Analytics',                                      'diploma',    true),
  ('data-science-and-applications', 21, 'BSDA2001', 'introduction-to-deep-learning-and-generative-ai', 'Introduction to Deep Learning and Generative AI',         'diploma',    true),
  ('data-science-and-applications', 22, 'BSCS3001', 'software-engineering',                            'Software Engineering',                                    'degree',     false),
  ('data-science-and-applications', 23, 'BSCS3002', 'software-testing',                                'Software Testing',                                        'degree',     false),
  ('data-science-and-applications', 24, 'BSCS3003', 'artificial-intelligence',                         'AI: Search Methods for Problem Solving',                  'degree',     false),
  ('data-science-and-applications', 25, 'BSCS3004', 'deep-learning',                                   'Deep Learning',                                           'degree',     false),
  ('data-science-and-applications', 26, 'BSGN3001', 'strategies-for-professional-growth',              'Strategies for Professional Growth',                      'degree',     false),
  ('data-science-and-applications', 27, 'BSBT4001', 'algorithmic-thinking-in-bioinformatics',          'Algorithmic Thinking in Bioinformatics',                  'degree',     true),
  ('data-science-and-applications', 28, 'BSBT4002', 'big-data-and-biological-networks',                'Big Data and Biological Networks',                        'degree',     true),
  ('data-science-and-applications', 29, 'BSCS4001', 'data-visualization-design',                       'Data Visualization Design',                               'degree',     true),
  ('data-science-and-applications', 30, 'BSEE4001', 'speech-technology',                               'Speech Technology',                                       'degree',     true),
  ('data-science-and-applications', 31, 'BSMS4002', 'design-thinking-for-data-driven-app-development', 'Design Thinking for Data-Driven App Development',         'degree',     true),
  ('data-science-and-applications', 32, 'BSMS4001', 'industry-40',                                     'Industry 4.0',                                            'degree',     true),
  ('data-science-and-applications', 33, 'BSMS3002', 'market-research',                                 'Market Research',                                         'degree',     true),
  ('data-science-and-applications', 34, 'BSCS4003', 'privacy-security-in-online-social-media',         'Privacy & Security in Online Social Media',               'degree',     true),
  ('data-science-and-applications', 35, 'BSDA5001', 'introduction-to-big-data',                        'Introduction to Big Data',                                'degree',     true),
  ('data-science-and-applications', 36, 'BSMS4003', 'financial-forensics',                             'Financial Forensics',                                     'degree',     true),
  ('data-science-and-applications', 37, 'BSMA3012', 'linear-statistical-models',                       'Linear Statistical Models',                               'degree',     true),
  ('data-science-and-applications', 38, 'BSCS4021', 'advanced-algorithms',                             'Advanced Algorithms',                                     'degree',     true),
  ('data-science-and-applications', 39, 'BSMA3014', 'statistical-computing',                           'Statistical Computing',                                   'degree',     true),
  ('data-science-and-applications', 40, 'BSCS3031', 'computer-system-design',                          'Computer Systems Design',                                 'degree',     true),
  ('data-science-and-applications', 41, 'BSCS3005', 'programming-in-c',                                'Programming in C',                                        'degree',     true),
  ('data-science-and-applications', 42, 'BSMA2001', 'mathematical-thinking',                           'Mathematical Thinking',                                   'degree',     true),
  ('data-science-and-applications', 43, 'BSDA5004', 'large-language-models',                           'Large Language Models',                                   'degree',     true),
  ('data-science-and-applications', 44, 'BSDA5005', 'natural-language-processing',                     'Introduction to Natural Language Processing (i-NLP)',     'degree',     true),
  ('data-science-and-applications', 45, 'BSDA5006', 'deep-learning-for-computer-vision',               'Deep Learning for Computer Vision',                       'degree',     true),
  ('data-science-and-applications', 46, 'BSMS3033', 'managerial-economics',                            'Managerial Economics',                                    'degree',     true),
  ('data-science-and-applications', 47, 'BSMS4023', 'game-theory-and-strategy',                        'Game Theory and Strategy',                                'degree',     true),
  ('data-science-and-applications', 48, 'BSMS3034', 'corporate-finance',                               'Corporate Finance',                                       'degree',     true),
  ('data-science-and-applications', 49, 'BSDA5013', 'deep-learning-practice',                          'Deep Learning Practice',                                  'degree',     true),
  ('data-science-and-applications', 50, 'BSCS4022', 'operating-systems',                               'Operating Systems',                                       'degree',     true),
  ('data-science-and-applications', 51, 'BSDA5002', 'mathematical-foundations-of-generative-ai',       'Mathematical Foundations of Generative AI',               'degree',     true),
  ('data-science-and-applications', 52, 'BSDA5003', 'algorithms-for-data-science-ads',                 'Algorithms for Data Science (ADS)',                       'degree',     true),
  ('data-science-and-applications', 53, 'BSDA5014', 'machine-learning-operations-mlops',               'Machine Learning Operations (MLOps)',                     'degree',     true),
  ('data-science-and-applications', 54, 'BSDA4001', 'data-science-and-ai-lab',                         'Data Science and AI Lab',                                 'degree',     true),
  ('data-science-and-applications', 55, 'BSCS4010', 'app-dev-lab',                                     'App Dev Lab',                                             'degree',     true),
  ('data-science-and-applications', 56, 'BSCS4024', 'computer-networks',                               'Computer Networks',                                       'degree',     true),
  ('data-science-and-applications', 57, 'BSCS3021', 'theory-of-computation',                           'Theory of Computation',                                   'degree',     true),
  ('data-science-and-applications', 58, 'BSDA5007', 'reinforcement-learning',                          'Reinforcement Learning',                                  'degree',     true),
  ('data-science-and-applications', 59, 'BSCS4032', 'compiler-design',                                 'Compiler Design',                                         'degree',     true),
  ('data-science-and-applications', 60, 'BSMA3001', 'discrete-mathematics',                            'Discrete Mathematics',                                    'degree',     true),
  ('data-science-and-applications', 61, 'BSDA6004', 'sequential-decision-making',                      'Sequential Decision Making',                              'degree',     true),
  ('data-science-and-applications', 62, 'BSMA3015', 'linear-models-with-applications',                 'Linear Models with Applications',                         'degree',     true),

  -- BS in Electronic Systems -------------------------------------------------------
  ('electronic-systems',  1, 'HS1101', 'english-i',                                       'English I',                                               'foundation', false),
  ('electronic-systems',  2, 'MA1101', 'math-for-electronics-i',                          'Math for Electronics I',                                  'foundation', false),
  ('electronic-systems',  3, 'HS1102', 'english-ii',                                      'English II',                                              'foundation', false),
  ('electronic-systems',  4, 'EE1101', 'electronic-systems-thinking-and-circuits',        'Electronic Systems Thinking and Circuits',                'foundation', false),
  ('electronic-systems',  5, 'CS1101', 'introduction-to-c-programming',                   'Introduction to C Programming',                           'foundation', false),
  ('electronic-systems',  6, 'CS1102', 'introduction-to-linux-and-programming',           'Introduction to Linux and Programming',                   'foundation', false),
  ('electronic-systems',  7, 'EE1102', 'digital-systems',                                 'Digital Systems',                                         'foundation', false),
  ('electronic-systems',  8, 'EE1103', 'electrical-and-electronic-circuits',              'Electrical and Electronic Circuits',                      'foundation', false),
  ('electronic-systems',  9, 'CS2101', 'embedded-c-programming',                          'Embedded C Programming',                                  'foundation', false),
  ('electronic-systems', 10, 'EE2101', 'signals-and-systems',                             'Signals and Systems',                                     'diploma',    false),
  ('electronic-systems', 11, 'EE2102', 'analog-electronic-systems',                       'Analog Electronic Systems',                               'diploma',    false),
  ('electronic-systems', 12, 'CS1002', 'programming-in-python',                           'Programming in Python',                                   'diploma',    false),
  ('electronic-systems', 13, 'EE2103', 'digital-system-design',                           'Digital System Design',                                   'diploma',    false),
  ('electronic-systems', 14, 'EE3101', 'digital-signal-processing',                       'Digital Signal Processing',                               'diploma',    false),
  ('electronic-systems', 15, 'EE3103', 'sensors-and-applications',                        'Sensors and Applications',                                'diploma',    false),
  ('electronic-systems', 16, 'EE4108', 'electronic-testing-and-measurement',              'Electronic Testing and Measurement',                      'diploma',    false),
  ('electronic-systems', 17, 'EE2106', 'computer-organisation',                           'Computer Organisation',                                   'diploma',    false),
  ('electronic-systems', 18, 'MA2101', 'math-for-electronics-ii',                         'Math for Electronics II',                                 'degree',     false),
  ('electronic-systems', 19, 'EE4101', 'embedded-linux-and-fpgas',                        'Embedded Linux and FPGAs',                                'degree',     false),
  ('electronic-systems', 20, 'EE3104', 'electromagnetic-fields-and-transmission-lines',   'Electromagnetic Fields and Transmission Lines',           'degree',     false),
  ('electronic-systems', 21, 'EE4102', 'electronic-product-design',                       'Electronic Product Design',                               'degree',     false),
  ('electronic-systems', 22, 'GN3001', 'strategies-for-professional-growth',              'Strategies for Professional Growth',                      'degree',     false),
  ('electronic-systems', 23, 'EE3102', 'control-engineering',                             'Control Engineering',                                     'degree',     false),
  ('electronic-systems', 24, 'MA3101', 'probability-and-statistics',                      'Probability and Statistics',                              'degree',     true),
  ('electronic-systems', 25, 'EE4103', 'communication-systems',                           'Communication Systems',                                   'degree',     true),
  ('electronic-systems', 26, 'EE5101', 'internet-of-things-iot',                          'Internet of Things (IoT)',                                'degree',     true),
  ('electronic-systems', 27, 'EE3106', 'semiconductor-devices-and-vlsi-technology',       'Semiconductor Devices and VLSI Technology',               'degree',     true),
  ('electronic-systems', 28, 'EE3107', 'analog-circuits',                                 'Analog Circuits',                                         'degree',     true),
  ('electronic-systems', 29, 'EE5102', 'digital-ic-design',                               'Digital IC Design',                                       'degree',     true),
  ('electronic-systems', 30, 'EE5103', 'power-management-for-electronic-systems',         'Power Management for Electronic Systems',                 'degree',     true),
  ('electronic-systems', 31, 'EE5104', 'biomedical-electronic-systems',                   'Biomedical Electronic Systems',                           'degree',     true),
  ('electronic-systems', 32, 'CS4022', 'operating-systems',                               'Operating Systems',                                       'degree',     true),
  ('electronic-systems', 33, 'CS2001', 'database-management-systems',                     'Database Management Systems',                             'degree',     true),
  ('electronic-systems', 34, 'CS2002', 'data-structures-and-algorithms',                  'Programming, Data Structures and Algorithms using Python','degree',     true),
  ('electronic-systems', 35, 'CS2003', 'modern-application-development-i',                'Modern Application Development I',                        'degree',     true),
  ('electronic-systems', 36, 'CS2004', 'machine-learning-foundations',                    'Machine Learning Foundations',                            'degree',     true),
  ('electronic-systems', 37, 'CS2005', 'programming-in-java',                             'Programming Concepts using Java',                         'degree',     true),
  ('electronic-systems', 38, 'CS2006', 'modern-application-development-ii',               'Modern Application Development II',                       'degree',     true),
  ('electronic-systems', 39, 'CS2007', 'machine-learning-techniques',                     'Machine Learning Techniques',                             'degree',     true),
  ('electronic-systems', 40, 'CS2008', 'machine-learning-practice',                       'Machine Learning Practice',                               'degree',     true),
  ('electronic-systems', 41, 'CS3004', 'deep-learning',                                   'Deep Learning',                                           'degree',     true),
  ('electronic-systems', 42, 'CS5003', 'deep-learning-for-computer-vision',               'Deep Learning for Computer Vision',                       'degree',     true),
  ('electronic-systems', 43, 'EE4001', 'speech-technology',                               'Speech Technology',                                       'degree',     true),
  ('electronic-systems', 44, 'DA5013', 'deep-learning-practice',                          'Deep Learning Practice',                                  'degree',     true),
  ('electronic-systems', 45, 'MS4001', 'industry-40',                                     'Industry 4.0',                                            'degree',     true),
  ('electronic-systems', 46, 'MS4002', 'design-thinking-for-data-driven-app-development', 'Design Thinking for Data-Driven App Development',         'degree',     true),
  ('electronic-systems', 47, 'MS4003', 'financial-forensics',                             'Financial Forensics',                                     'degree',     true),
  ('electronic-systems', 48, 'MS3002', 'market-research',                                 'Market Research',                                         'degree',     true),
  ('electronic-systems', 49, 'MS4023', 'game-theory-and-strategy',                        'Game Theory and Strategy',                                'degree',     true),
  ('electronic-systems', 50, 'MS3033', 'managerial-economics',                            'Managerial Economics',                                    'degree',     true),
  ('electronic-systems', 51, 'MS3034', 'corporate-finance',                               'Corporate Finance',                                       'degree',     true),

  -- BS in Management and Data Science ----------------------------------------------
  ('management-and-data-science',  1, 'BSMA1001', 'mathematics-i',                            'Mathematics for Data Science I',          'foundation', false),
  ('management-and-data-science',  2, 'BSMA1002', 'statistics-i',                             'Statistics for Data Science I',           'foundation', false),
  ('management-and-data-science',  3, 'BSCS1001', 'computational-thinking',                   'Computational Thinking',                  'foundation', false),
  ('management-and-data-science',  4, 'BSHS1001', 'english-i',                                'English I',                               'foundation', false),
  ('management-and-data-science',  5, 'BSMS1201', 'principles-of-economics',                  'Principles of Economics',                 'foundation', false),
  ('management-and-data-science',  6, 'BSMS1202', 'financial-accounting',                     'Financial Accounting',                    'foundation', false),
  ('management-and-data-science',  7, 'BSMS1203', 'business-statistics',                      'Business Statistics',                     'foundation', false),
  ('management-and-data-science',  8, 'BSMS1204', 'management-thought-and-practice',          'Management Thought and Practice',         'foundation', false),
  ('management-and-data-science',  9, 'BSMS2201', 'python-for-data-analytics',                'Python for Data Analytics',               'diploma',    false),
  ('management-and-data-science', 10, 'BSMS2202', 'data-management',                          'Data Management',                         'diploma',    false),
  ('management-and-data-science', 11, 'BSMS2203', 'analysis-of-economic-data',                'Analysis of Economic Data',               'diploma',    false),
  ('management-and-data-science', 12, 'BSMS3201', 'marketing-analytics',                      'Marketing Analytics',                     'diploma',    false),
  ('management-and-data-science', 13, 'BSMS3202', 'hr-analytics',                             'HR Analytics',                            'diploma',    false),
  ('management-and-data-science', 14, 'BSMS3203', 'financial-analytics',                      'Financial Analytics',                     'diploma',    false),
  ('management-and-data-science', 15, 'BSMS2204', 'operations-management',                    'Operations Management',                   'diploma',    false),
  ('management-and-data-science', 16, 'BSMS3204', 'supply-chain-analytics',                   'Supply Chain Analytics',                  'diploma',    false),
  ('management-and-data-science', 17, 'BSMS2205', 'corporate-finance-mg',                     'Corporate Finance',                       'diploma',    false),
  ('management-and-data-science', 18, 'BSMS2206', 'organizational-behaviour',                 'Organizational Behaviour',                'diploma',    false),
  ('management-and-data-science', 19, 'BSMS3205', 'money-banking-and-financial-markets',      'Money, Banking and Financial Markets',    'diploma',    false),
  ('management-and-data-science', 20, 'BSMS2207', 'marketing-management',                     'Marketing Management',                    'diploma',    false),
  ('management-and-data-science', 21, 'BSMS2208', 'macroeconomics',                           'Macroeconomics',                          'diploma',    false),
  ('management-and-data-science', 22, 'BSMS3206', 'managerial-economics-mg',                  'Managerial Economics',                    'diploma',    false),
  ('management-and-data-science', 23, 'BSGN3001', 'strategies-for-professional-growth',       'Strategies for Professional Growth',      'degree',     false),
  ('management-and-data-science', 24, 'BSMS3207', 'genai-for-business',                       'GenAI for Business',                      'degree',     false),
  ('management-and-data-science', 25, 'BSMS3208', 'digital-business',                         'Digital Business',                        'degree',     false),
  ('management-and-data-science', 26, 'BSMS3209', 'logistics-and-supply-chain-management',    'Logistics and Supply Chain Management',   'degree',     false),
  ('management-and-data-science', 27, 'BSMS4201', 'applied-time-series-analysis',             'Applied Time Series Analysis',            'degree',     false),
  ('management-and-data-science', 28, 'BSMS4202', 'market-intelligence',                      'Market Intelligence',                     'degree',     false),
  ('management-and-data-science', 29, NULL,       'introduction-to-game-theory',              'Introduction to Game Theory',             'degree',     true),
  ('management-and-data-science', 30, NULL,       'public-finance',                           'Public Finance',                          'degree',     true),
  ('management-and-data-science', 31, NULL,       'economics-of-ai',                          'Economics of AI',                         'degree',     true),
  ('management-and-data-science', 32, NULL,       'industrial-organisation',                  'Industrial Organisation',                 'degree',     true),
  ('management-and-data-science', 33, NULL,       'research-design-for-social-data-science',  'Research Design for Social Data Science', 'degree',     true),
  ('management-and-data-science', 34, NULL,       'project-finance',                          'Project Finance',                         'degree',     true),
  ('management-and-data-science', 35, NULL,       'corporate-valuation',                      'Corporate Valuation',                     'degree',     true),
  ('management-and-data-science', 36, NULL,       'financial-forensics',                      'Financial Forensics',                     'degree',     true),
  ('management-and-data-science', 37, NULL,       'alm-and-risk',                             'ALM and Risk',                            'degree',     true),
  ('management-and-data-science', 38, NULL,       'capital-markets-and-derivatives',          'Capital Markets and Derivatives',         'degree',     true),
  ('management-and-data-science', 39, NULL,       'digital-marketing',                        'Digital Marketing',                       'degree',     true),
  ('management-and-data-science', 40, NULL,       'brand-management',                         'Brand Management',                        'degree',     true),
  ('management-and-data-science', 41, NULL,       'consumer-behavior',                        'Consumer Behavior',                       'degree',     true),
  ('management-and-data-science', 42, NULL,       'design-thinking',                          'Design Thinking',                         'degree',     true),
  ('management-and-data-science', 43, NULL,       'computational-optimization',               'Computational Optimization',              'degree',     true),
  ('management-and-data-science', 44, NULL,       'business-research-methods',                'Business Research Methods',               'degree',     true),
  ('management-and-data-science', 45, NULL,       'sustainable-business-models',              'Sustainable Business Models',             'degree',     true),
  ('management-and-data-science', 46, NULL,       'digital-business-strategy-and-models',     'Digital Business Strategy and Models',    'degree',     true),
  ('management-and-data-science', 47, NULL,       'family-business',                          'Family Business',                         'degree',     true),
  ('management-and-data-science', 48, NULL,       'social-media-computing',                   'Social Media Computing',                  'degree',     true),
  ('management-and-data-science', 49, NULL,       'performance-management',                   'Performance Management',                  'degree',     true),
  ('management-and-data-science', 50, NULL,       'responsible-ai',                           'Responsible AI',                          'degree',     true),

  -- BS in Aeronautics and Space Technology -----------------------------------------
  ('aeronautics-and-space-technology',  1, 'BSHS1001', 'english-i',                                    'English I',                                           'foundation', false),
  ('aeronautics-and-space-technology',  2, 'BSMA1101', 'math-for-electronics-i',                       'Math for Electronics I',                              'foundation', false),
  ('aeronautics-and-space-technology',  3, 'BSCS1101', 'introduction-to-c-programming',                'Introduction to C Programming',                       'foundation', false),
  ('aeronautics-and-space-technology',  4, 'BSEE1101', 'electronic-systems-thinking-and-circuits',     'Electronic Systems Thinking and Circuits',            'foundation', false),
  ('aeronautics-and-space-technology',  5, 'BSHS1002', 'english-ii',                                   'English II',                                          'foundation', false),
  ('aeronautics-and-space-technology',  6, 'BSMA1301', 'math-for-electronics-ii-ae',                   'Math for Electronics II',                             'foundation', false),
  ('aeronautics-and-space-technology',  7, 'BSAS1301', 'introduction-to-aerospace-systems',            'Introduction to Aerospace Systems',                   'foundation', false),
  ('aeronautics-and-space-technology',  8, 'BSAS1302', 'engineering-mechanics',                        'Engineering Mechanics',                               'foundation', false),
  ('aeronautics-and-space-technology',  9, 'BSAS2301', 'thermodynamics-for-aerospace-engineers',       'Thermodynamics for Aerospace Engineers',              'diploma',    false),
  ('aeronautics-and-space-technology', 10, 'BSAS2302', 'fluid-mechanics',                              'Fluid Mechanics',                                     'diploma',    false),
  ('aeronautics-and-space-technology', 11, 'BSAS2303', 'basic-strength-of-materials',                  'Basic Strength of Materials',                         'diploma',    false),
  ('aeronautics-and-space-technology', 12, 'BSMA2301', 'math-for-aeronautical-engineering',            'Math for Aeronautical Engineering',                   'diploma',    false),
  ('aeronautics-and-space-technology', 13, 'BSEE2101', 'signals-and-systems',                          'Signals and Systems',                                 'diploma',    false),
  ('aeronautics-and-space-technology', 14, 'BSAS2304', 'materials-and-manufacture-for-aeronautical-engineers', 'Materials & Manufacture for Aeronautical Engineers', 'diploma', false),
  ('aeronautics-and-space-technology', 15, 'BSCS2004', 'machine-learning-foundations',                 'Machine Learning Foundations',                        'diploma',    false),
  ('aeronautics-and-space-technology', 16, 'BSAS3301', 'aerodynamics',                                 'Aerodynamics',                                        'diploma',    false),
  ('aeronautics-and-space-technology', 17, 'BSAS3302', 'gas-dynamics',                                 'Gas Dynamics',                                        'diploma',    false),
  ('aeronautics-and-space-technology', 18, 'BSAS3303', 'flight-dynamics-i',                            'Flight Dynamics I',                                   'diploma',    false),
  ('aeronautics-and-space-technology', 19, 'BSAS3304', 'applied-computational-fluid-dynamics-cfd',     'Applied Computational Fluid Dynamics (CFD)',          'diploma',    false),
  ('aeronautics-and-space-technology', 20, 'BSAS3305', 'finite-element-analysis-fea',                  'Finite Element Analysis (FEA)',                       'diploma',    false),
  ('aeronautics-and-space-technology', 21, 'BSAS4301', 'advanced-structural-mechanics',                'Advanced Structural Mechanics',                       'degree',     false),
  ('aeronautics-and-space-technology', 22, 'BSAS4302', 'aircraft-and-spacecraft-dynamics',             'Aircraft and Spacecraft Dynamics',                    'degree',     false),
  ('aeronautics-and-space-technology', 23, 'BSAS4303', 'gas-turbine-propulsion',                       'Gas Turbine Propulsion',                              'degree',     false),
  ('aeronautics-and-space-technology', 24, 'BSAS4304', 'vibrations-and-aero-elasticity',               'Vibrations and Aero-Elasticity',                      'degree',     false),
  ('aeronautics-and-space-technology', 25, 'BSAS4305', 'rocket-propulsion-for-space-applications',     'Rocket Propulsion for Space Applications',            'degree',     false),
  ('aeronautics-and-space-technology', 26, 'BSAS4306', 'aircraft-structures',                          'Aircraft Structures',                                 'degree',     false),
  ('aeronautics-and-space-technology', 27, 'BSAS4307', 'aerospace-systems-control-and-estimation',     'Aerospace Systems Control and Estimation',            'degree',     false),
  ('aeronautics-and-space-technology', 28, 'BSMS3033', 'managerial-economics',                         'Managerial Economics',                                'degree',     false),
  ('aeronautics-and-space-technology', 29, 'BSGN3001', 'strategies-for-professional-growth',           'Strategies for Professional Growth',                  'degree',     false);

-- Courses the catalog names that do not exist yet. A shared course takes the
-- level of the first degree that lists it (Data Science, then the page order).
INSERT INTO public.courses (name, slug, level)
SELECT DISTINCT ON (k.slug) k.title, k.slug, k.level
FROM catalog k
JOIN public.degrees d ON d.slug = k.degree
ORDER BY k.slug, d.position, k.position
ON CONFLICT (slug) DO NOTHING;

-- Official titles for the Data Science courses seeded under short names
-- ("Mathematics I" becomes "Mathematics for Data Science I"). Slugs stay.
UPDATE public.courses c
SET name = k.title, updated_at = now()
FROM catalog k
WHERE k.degree = 'data-science-and-applications'
  AND c.slug = k.slug
  AND c.name IS DISTINCT FROM k.title;

INSERT INTO public.degree_courses (degree_slug, course_id, level, code, elective, position)
SELECT k.degree, c.id, k.level, k.code, k.elective, k.position
FROM catalog k
JOIN public.courses c ON c.slug = k.slug
ON CONFLICT (degree_slug, course_id) DO UPDATE
SET level = EXCLUDED.level, code = EXCLUDED.code,
    elective = EXCLUDED.elective, position = EXCLUDED.position;

-- Importer lookups: official titles and codes resolve a PDF heading without a
-- hand-written alias. An alias that is already taken keeps its course. When two
-- courses share a title ("Corporate Finance" in DS and Management), the one in
-- the earlier degree (Data Science first) claims it.
INSERT INTO public.course_aliases (course_id, alias)
SELECT DISTINCT ON (lower(c.name)) c.id, lower(c.name)
FROM public.courses c
LEFT JOIN public.degree_courses dc ON dc.course_id = c.id
LEFT JOIN public.degrees d ON d.slug = dc.degree_slug
ORDER BY lower(c.name), d.position NULLS LAST, c.created_at
ON CONFLICT (alias) DO NOTHING;

INSERT INTO public.course_aliases (course_id, alias)
SELECT DISTINCT ON (lower(dc.code)) dc.course_id, lower(dc.code)
FROM public.degree_courses dc
JOIN public.degrees d ON d.slug = dc.degree_slug
WHERE dc.code IS NOT NULL
ORDER BY lower(dc.code), d.position
ON CONFLICT (alias) DO NOTHING;

DROP TABLE IF EXISTS pg_temp.catalog;
