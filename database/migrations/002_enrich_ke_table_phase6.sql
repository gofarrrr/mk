-- Migration: 002_enrich_ke_table_phase6.sql
-- Phase 6 Data-Centric Enhancement: Rich Knowledge Elements with N-Way Interactions
-- 
-- This migration enhances the knowledge_elements table to support the Phase 5 transformation
-- data structure with prompt integration guides, bias vulnerabilities, ethical considerations,
-- expertise patterns, and implements the n-way interactions relationship system.

BEGIN;

-- =============================================================================
-- PART 1: Enhance knowledge_elements table with Phase 6 rich data fields
-- =============================================================================

-- Add the critical new columns for Phase 6 enhancement
ALTER TABLE knowledge_elements 
ADD COLUMN IF NOT EXISTS prompt_integration_guide TEXT,
ADD COLUMN IF NOT EXISTS bias_vulnerabilities TEXT[],
ADD COLUMN IF NOT EXISTS ethical_considerations TEXT,
ADD COLUMN IF NOT EXISTS expertise_patterns TEXT,
ADD COLUMN IF NOT EXISTS enhancement_sources TEXT[],
ADD COLUMN IF NOT EXISTS phase5_metadata JSONB;

-- Add columns for better domain categorization
ALTER TABLE knowledge_elements 
ADD COLUMN IF NOT EXISTS cognitive_tool_type_enum VARCHAR(50),
ADD COLUMN IF NOT EXISTS ke_type_enum VARCHAR(50);

-- Add indexing and performance columns
ALTER TABLE knowledge_elements 
ADD COLUMN IF NOT EXISTS cache_priority INTEGER DEFAULT 5 CHECK (cache_priority >= 1 AND cache_priority <= 10),
ADD COLUMN IF NOT EXISTS last_used_at TIMESTAMP,
ADD COLUMN IF NOT EXISTS usage_count INTEGER DEFAULT 0;

-- Update existing columns to support enhanced functionality
ALTER TABLE knowledge_elements 
ALTER COLUMN effectiveness_score TYPE DECIMAL(3,2),
ALTER COLUMN complexity_level TYPE INTEGER,
ADD CONSTRAINT check_effectiveness_score CHECK (effectiveness_score >= 0.0 AND effectiveness_score <= 1.0),
ADD CONSTRAINT check_complexity_level CHECK (complexity_level >= 1 AND complexity_level <= 10);

-- =============================================================================
-- PART 2: Create knowledge_element_relationships table for N-Way Interactions
-- =============================================================================

CREATE TABLE IF NOT EXISTS knowledge_element_relationships (
    relationship_id VARCHAR(255) PRIMARY KEY,
    source_ke_id VARCHAR(255) NOT NULL,
    target_ke_id VARCHAR(255) NOT NULL,
    
    -- Relationship classification
    relationship_type VARCHAR(100) NOT NULL,
    strength_score DECIMAL(3,2) NOT NULL DEFAULT 0.5 CHECK (strength_score >= 0.0 AND strength_score <= 1.0),
    
    -- Relationship details
    description TEXT NOT NULL,
    mechanism TEXT,
    applicable_contexts TEXT[],
    
    -- Synergy analysis - CRITICAL FOR P7 (Model Synergies)
    synergy_potential DECIMAL(3,2) DEFAULT 0.5 CHECK (synergy_potential >= 0.0 AND synergy_potential <= 1.0),
    conflict_potential DECIMAL(3,2) DEFAULT 0.0 CHECK (conflict_potential >= 0.0 AND conflict_potential <= 1.0),
    
    -- Usage guidance for LLM integration
    instruction_cue TEXT,
    
    -- Metadata
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Foreign key constraints
    FOREIGN KEY (source_ke_id) REFERENCES knowledge_elements(ke_id) ON DELETE CASCADE,
    FOREIGN KEY (target_ke_id) REFERENCES knowledge_elements(ke_id) ON DELETE CASCADE,
    
    -- Ensure no self-relationships and no duplicates
    CHECK (source_ke_id != target_ke_id),
    UNIQUE(source_ke_id, target_ke_id, relationship_type)
);

-- =============================================================================
-- PART 3: Create high-performance indexes for Phase 6 queries
-- =============================================================================

-- GIN indexes for array columns (enables fast "contains" queries)
CREATE INDEX IF NOT EXISTS idx_ke_bias_vulnerabilities_gin 
ON knowledge_elements USING GIN (bias_vulnerabilities);

CREATE INDEX IF NOT EXISTS idx_ke_enhancement_sources_gin 
ON knowledge_elements USING GIN (enhancement_sources);

CREATE INDEX IF NOT EXISTS idx_ke_domain_tags_gin 
ON knowledge_elements USING GIN (domain_tags);

-- JSONB index for flexible phase5_metadata queries
CREATE INDEX IF NOT EXISTS idx_ke_phase5_metadata_gin 
ON knowledge_elements USING GIN (phase5_metadata);

-- Text search index for prompt integration guides (enables semantic search)
CREATE INDEX IF NOT EXISTS idx_ke_prompt_integration_guide_text 
ON knowledge_elements USING GIN (to_tsvector('english', prompt_integration_guide));

-- Composite indexes for common query patterns
CREATE INDEX IF NOT EXISTS idx_ke_type_effectiveness 
ON knowledge_elements (ke_type, effectiveness_score DESC);

CREATE INDEX IF NOT EXISTS idx_ke_cache_priority_active 
ON knowledge_elements (cache_priority DESC, is_active) 
WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS idx_ke_complexity_domain 
ON knowledge_elements (complexity_level, domain_tags);

-- Relationship table indexes for P7 synergy analysis
CREATE INDEX IF NOT EXISTS idx_rel_source_ke_active 
ON knowledge_element_relationships (source_ke_id, is_active) 
WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS idx_rel_target_ke_active 
ON knowledge_element_relationships (target_ke_id, is_active) 
WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS idx_rel_type_strength 
ON knowledge_element_relationships (relationship_type, strength_score DESC);

CREATE INDEX IF NOT EXISTS idx_rel_synergy_potential 
ON knowledge_element_relationships (synergy_potential DESC) 
WHERE synergy_potential > 0.5;

-- =============================================================================
-- PART 4: Create views for enhanced queries
-- =============================================================================

-- View for knowledge elements with their incoming and outgoing relationships
CREATE OR REPLACE VIEW knowledge_elements_with_relationships AS
SELECT 
    ke.*,
    COALESCE(incoming.incoming_relationships, 0) as incoming_relationship_count,
    COALESCE(outgoing.outgoing_relationships, 0) as outgoing_relationship_count,
    COALESCE(synergies.synergistic_relationships, 0) as synergistic_relationship_count
FROM knowledge_elements ke
LEFT JOIN (
    SELECT target_ke_id, COUNT(*) as incoming_relationships
    FROM knowledge_element_relationships 
    WHERE is_active = TRUE
    GROUP BY target_ke_id
) incoming ON ke.ke_id = incoming.target_ke_id
LEFT JOIN (
    SELECT source_ke_id, COUNT(*) as outgoing_relationships
    FROM knowledge_element_relationships 
    WHERE is_active = TRUE
    GROUP BY source_ke_id
) outgoing ON ke.ke_id = outgoing.source_ke_id
LEFT JOIN (
    SELECT source_ke_id, COUNT(*) as synergistic_relationships
    FROM knowledge_element_relationships 
    WHERE is_active = TRUE AND synergy_potential > 0.5
    GROUP BY source_ke_id
) synergies ON ke.ke_id = synergies.source_ke_id;

-- View for high-synergy knowledge element pairs (critical for P7)
CREATE OR REPLACE VIEW high_synergy_ke_pairs AS
SELECT 
    rel.relationship_id,
    rel.source_ke_id,
    source_ke.ke_name as source_name,
    rel.target_ke_id,
    target_ke.ke_name as target_name,
    rel.relationship_type,
    rel.strength_score,
    rel.synergy_potential,
    rel.description,
    rel.instruction_cue
FROM knowledge_element_relationships rel
JOIN knowledge_elements source_ke ON rel.source_ke_id = source_ke.ke_id
JOIN knowledge_elements target_ke ON rel.target_ke_id = target_ke.ke_id
WHERE rel.is_active = TRUE 
  AND rel.synergy_potential > 0.6
  AND source_ke.is_active = TRUE 
  AND target_ke.is_active = TRUE
ORDER BY rel.synergy_potential DESC, rel.strength_score DESC;

-- =============================================================================
-- PART 5: Create functions for intelligent knowledge element queries
-- =============================================================================

-- Function to find knowledge elements vulnerable to specific biases (for P6)
CREATE OR REPLACE FUNCTION find_ke_by_bias_vulnerability(bias_name TEXT)
RETURNS TABLE (
    ke_id VARCHAR(255),
    ke_name TEXT,
    ke_type TEXT,
    bias_vulnerabilities TEXT[],
    prompt_integration_guide TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        ke.ke_id,
        ke.ke_name,
        ke.ke_type,
        ke.bias_vulnerabilities,
        ke.prompt_integration_guide
    FROM knowledge_elements ke
    WHERE ke.is_active = TRUE 
      AND bias_name = ANY(ke.bias_vulnerabilities)
    ORDER BY ke.effectiveness_score DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to find synergistic knowledge elements for a given set (for P7)
CREATE OR REPLACE FUNCTION find_synergistic_elements(input_ke_ids TEXT[])
RETURNS TABLE (
    ke_id VARCHAR(255),
    ke_name TEXT,
    synergy_score DECIMAL,
    relationship_descriptions TEXT[]
) AS $$
BEGIN
    RETURN QUERY
    WITH synergy_candidates AS (
        SELECT 
            rel.target_ke_id as candidate_ke_id,
            AVG(rel.synergy_potential) as avg_synergy,
            ARRAY_AGG(rel.description) as descriptions
        FROM knowledge_element_relationships rel
        WHERE rel.source_ke_id = ANY(input_ke_ids)
          AND rel.is_active = TRUE
          AND rel.synergy_potential > 0.5
          AND rel.target_ke_id != ALL(input_ke_ids)  -- Exclude input elements
        GROUP BY rel.target_ke_id
        HAVING COUNT(*) >= 2  -- Must have synergy with at least 2 input elements
    )
    SELECT 
        sc.candidate_ke_id,
        ke.ke_name,
        sc.avg_synergy,
        sc.descriptions
    FROM synergy_candidates sc
    JOIN knowledge_elements ke ON sc.candidate_ke_id = ke.ke_id
    WHERE ke.is_active = TRUE
    ORDER BY sc.avg_synergy DESC
    LIMIT 10;
END;
$$ LANGUAGE plpgsql;

-- Function to get prompt integration context for selected knowledge elements
CREATE OR REPLACE FUNCTION get_prompt_integration_context(ke_ids TEXT[])
RETURNS TABLE (
    ke_id VARCHAR(255),
    ke_name TEXT,
    prompt_integration_guide TEXT,
    expertise_patterns TEXT,
    ethical_considerations TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        ke.ke_id,
        ke.ke_name,
        ke.prompt_integration_guide,
        ke.expertise_patterns,
        ke.ethical_considerations
    FROM knowledge_elements ke
    WHERE ke.ke_id = ANY(ke_ids)
      AND ke.is_active = TRUE
    ORDER BY ke.cache_priority DESC, ke.effectiveness_score DESC;
END;
$$ LANGUAGE plpgsql;

-- =============================================================================
-- PART 6: Update triggers for automatic maintenance
-- =============================================================================

-- Trigger to automatically update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply the trigger to both tables
DROP TRIGGER IF EXISTS update_ke_updated_at ON knowledge_elements;
CREATE TRIGGER update_ke_updated_at
    BEFORE UPDATE ON knowledge_elements
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_rel_updated_at ON knowledge_element_relationships;
CREATE TRIGGER update_rel_updated_at
    BEFORE UPDATE ON knowledge_element_relationships
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Trigger to update usage statistics
CREATE OR REPLACE FUNCTION increment_ke_usage()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE knowledge_elements 
    SET usage_count = usage_count + 1,
        last_used_at = CURRENT_TIMESTAMP
    WHERE ke_id = NEW.ke_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- =============================================================================
-- PART 7: Insert sample relationship data (if knowledge elements exist)
-- =============================================================================

-- Insert sample relationships for demonstration (only if elements exist)
INSERT INTO knowledge_element_relationships (
    relationship_id, source_ke_id, target_ke_id, relationship_type, 
    strength_score, description, synergy_potential, instruction_cue
) 
SELECT 
    'rel_association_rationalization',
    'ke_association',
    'ke_rationalization', 
    'synergistic',
    0.85,
    'Association creates the emotional connections that Rationalization then defends with logical-sounding explanations',
    0.90,
    'When analyzing decisions, examine both the associative triggers AND the rationalized explanations'
WHERE EXISTS (SELECT 1 FROM knowledge_elements WHERE ke_id = 'ke_association')
  AND EXISTS (SELECT 1 FROM knowledge_elements WHERE ke_id = 'ke_rationalization')
ON CONFLICT (source_ke_id, target_ke_id, relationship_type) DO NOTHING;

-- =============================================================================
-- PART 8: Performance and maintenance
-- =============================================================================

-- Update table statistics for query optimizer
ANALYZE knowledge_elements;
ANALYZE knowledge_element_relationships;

-- Create a maintenance function to clean up old usage data
CREATE OR REPLACE FUNCTION cleanup_old_ke_usage_data(days_old INTEGER DEFAULT 90)
RETURNS INTEGER AS $$
DECLARE
    rows_affected INTEGER;
BEGIN
    -- Reset usage count for elements not used in X days
    UPDATE knowledge_elements 
    SET usage_count = 0
    WHERE last_used_at < CURRENT_TIMESTAMP - INTERVAL '1 day' * days_old
      OR last_used_at IS NULL;
    
    GET DIAGNOSTICS rows_affected = ROW_COUNT;
    RETURN rows_affected;
END;
$$ LANGUAGE plpgsql;

COMMIT;

-- =============================================================================
-- MIGRATION SUMMARY
-- =============================================================================
-- 
-- This migration implements Phase 6 Data-Centric Enhancement:
-- 
-- ✅ Enhanced knowledge_elements table with:
--    - prompt_integration_guide (THE KEY FIELD for LLM routing)
--    - bias_vulnerabilities[] (for P6 Bias Mitigation)
--    - ethical_considerations (for P10 Ethical Standards)  
--    - expertise_patterns (for P9 Persona Invocation)
--    - enhancement_sources[] and phase5_metadata
-- 
-- ✅ New knowledge_element_relationships table for:
--    - N-way interactions between knowledge elements
--    - Synergy and conflict analysis for P7 (Model Synergies)
--    - Instruction cues for intelligent LLM prompting
-- 
-- ✅ High-performance indexes:
--    - GIN indexes on array columns for fast "contains" queries
--    - Text search on prompt integration guides
--    - Composite indexes for common query patterns
-- 
-- ✅ Intelligent query functions:
--    - find_ke_by_bias_vulnerability() for P6
--    - find_synergistic_elements() for P7
--    - get_prompt_integration_context() for enhanced LLM routing
-- 
-- ✅ Views and maintenance:
--    - knowledge_elements_with_relationships view
--    - high_synergy_ke_pairs view for P7
--    - Automatic timestamp updates and usage tracking
-- 
-- This schema now supports the full Phase 5 intellectual property with
-- intelligent querying capabilities that enable the V3 architecture to
-- leverage the rich knowledge element data for sophisticated cognitive processing.
-- =============================================================================