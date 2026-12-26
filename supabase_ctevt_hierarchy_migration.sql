-- ==============================================================================
-- GLOBAL ERA ERP — CTEVT 6-STAGE ACADEMIC HIERARCHY ADDITIVE MIGRATION
-- Safe, idempotent ALTER TABLE migration (preserves 100% of existing rows)
-- Stages: Course -> Curriculum/Syllabus Module -> Work Plan -> Lesson Plan
--         -> Daily Class & Lab Log Book -> Competency Evaluation -> Progress
-- ==============================================================================

-- 1. Syllabus Modules: structured Key Tasks & Module Weightage
ALTER TABLE syllabi
  ADD COLUMN IF NOT EXISTS key_tasks TEXT,
  ADD COLUMN IF NOT EXISTS max_marks INT DEFAULT 100;

-- 2. Lesson Plans: direct Syllabus Module link & 4-Step Teaching Activities
ALTER TABLE lesson_plans
  ADD COLUMN IF NOT EXISTS syllabus_id TEXT REFERENCES syllabi(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS teaching_activities TEXT;

-- 3. Daily Class & Lab Log Books: Theory/Practical split, Auto-Participation & Photo Evidence
ALTER TABLE log_books
  ADD COLUMN IF NOT EXISTS syllabus_id TEXT REFERENCES syllabi(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS work_plan_id TEXT REFERENCES work_plans(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS duration_hours NUMERIC DEFAULT 2.0,
  ADD COLUMN IF NOT EXISTS theory_hours NUMERIC DEFAULT 0.5,
  ADD COLUMN IF NOT EXISTS practical_hours NUMERIC DEFAULT 1.5,
  ADD COLUMN IF NOT EXISTS theory_completed BOOLEAN DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS practical_completed BOOLEAN DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS present_count INT DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_students INT DEFAULT 0,
  ADD COLUMN IF NOT EXISTS shift TEXT DEFAULT 'A',
  ADD COLUMN IF NOT EXISTS session_label TEXT,
  ADD COLUMN IF NOT EXISTS evidence_urls JSONB DEFAULT '[]'::jsonb;

-- 4. Competency Evaluations: Theory (/20), Practical (/80), Grade, Criteria & Remarks
ALTER TABLE evaluations
  ADD COLUMN IF NOT EXISTS theory_marks NUMERIC DEFAULT 0,
  ADD COLUMN IF NOT EXISTS practical_marks NUMERIC DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_marks NUMERIC DEFAULT 0,
  ADD COLUMN IF NOT EXISTS grade TEXT DEFAULT 'Competent',
  ADD COLUMN IF NOT EXISTS competency_status TEXT DEFAULT 'Competent',
  ADD COLUMN IF NOT EXISTS performance_criteria JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS evaluator_remarks TEXT;
