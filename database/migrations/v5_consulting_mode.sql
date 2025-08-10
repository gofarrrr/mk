-- Consulting Mode Database Migration v5.0
-- Enables consulting-grade analysis with Issue Trees and hybrid storage

-- Enable ltree extension for hierarchical data
CREATE EXTENSION IF NOT EXISTS ltree;

-- Add analysis_mode column to existing gop_executions table
ALTER TABLE gop_executions 
ADD COLUMN analysis_mode VARCHAR(50) DEFAULT 'standard' CHECK (analysis_mode IN ('standard', 'consulting_grade', 'consulting_lite'));

-- Add hypothesis tracking to existing executions
ALTER TABLE gop_executions 
ADD COLUMN hypothesis_tracker JSONB DEFAULT NULL;

-- Create consulting-specific executions table (hybrid approach)
CREATE TABLE consulting_executions (
    id SERIAL PRIMARY KEY,
    gop_execution_id INTEGER NOT NULL REFERENCES gop_executions(id) ON DELETE CASCADE,
    
    -- Consulting-specific metadata
    consulting_frameworks_applied TEXT[] DEFAULT ARRAY[]::TEXT[],
    mece_validation_results JSONB DEFAULT NULL,
    pyramid_structure_score DECIMAL(3,2) DEFAULT NULL,
    strategic_depth_score DECIMAL(3,2) DEFAULT NULL,
    hypothesis_evolution JSONB DEFAULT NULL,
    
    -- Quality metrics
    consulting_grade_score DECIMAL(3,2) DEFAULT NULL,
    executive_readiness BOOLEAN DEFAULT FALSE,
    
    -- Performance tracking
    total_validation_time_ms INTEGER DEFAULT 0,
    framework_application_time_ms INTEGER DEFAULT 0,
    
    -- Audit trail
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index on gop_execution_id for fast joins
CREATE INDEX idx_consulting_executions_gop_id ON consulting_executions(gop_execution_id);
CREATE INDEX idx_consulting_executions_score ON consulting_executions(consulting_grade_score DESC);

-- Issue Trees table using ltree for hierarchical data
CREATE TABLE issue_trees (
    id SERIAL PRIMARY KEY,
    gop_execution_id INTEGER NOT NULL REFERENCES gop_executions(id) ON DELETE CASCADE,
    
    -- Hierarchical structure using ltree
    path LTREE NOT NULL,
    materialized_path TEXT NOT NULL, -- Backup for query optimization
    
    -- Node data
    node_id UUID DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    description TEXT,
    node_type VARCHAR(50) DEFAULT 'branch' CHECK (node_type IN ('root', 'branch', 'leaf')),
    
    -- MECE validation per node
    mece_validation JSONB DEFAULT NULL,
    overlap_score DECIMAL(3,2) DEFAULT 0.0,
    coverage_score DECIMAL(3,2) DEFAULT 0.0,
    
    -- Analysis metadata
    hypothesis_test_result JSONB DEFAULT NULL,
    evidence_strength DECIMAL(3,2) DEFAULT NULL,
    actionability_score DECIMAL(3,2) DEFAULT NULL,
    
    -- Tree structure metadata
    depth_level INTEGER NOT NULL DEFAULT 0,
    child_count INTEGER DEFAULT 0,
    is_expanded BOOLEAN DEFAULT TRUE,
    
    -- Audit trail
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes for ltree queries (GIST for hierarchical operations)
CREATE INDEX idx_issue_trees_path ON issue_trees USING GIST (path);
CREATE INDEX idx_issue_trees_execution ON issue_trees(gop_execution_id);
CREATE INDEX idx_issue_trees_materialized ON issue_trees(materialized_path);
CREATE INDEX idx_issue_trees_node_id ON issue_trees(node_id);

-- Specialized index for tree traversal queries
CREATE INDEX idx_issue_trees_parent ON issue_trees(gop_execution_id, (subpath(path, 0, nlevel(path)-1)));

-- MECE validation results table for detailed tracking
CREATE TABLE mece_validations (
    id SERIAL PRIMARY KEY,
    gop_execution_id INTEGER NOT NULL REFERENCES gop_executions(id) ON DELETE CASCADE,
    principle_name VARCHAR(10) NOT NULL, -- P0, P3, P4, etc.
    
    -- MECE metrics
    total_categories INTEGER NOT NULL,
    overlap_count INTEGER DEFAULT 0,
    coverage_gaps INTEGER DEFAULT 0,
    mece_score DECIMAL(4,3) NOT NULL, -- 0.000 to 1.000
    
    -- Detailed results
    overlaps_detected JSONB DEFAULT NULL,
    gaps_identified JSONB DEFAULT NULL,
    recommendations JSONB DEFAULT NULL,
    
    -- Performance
    validation_time_ms INTEGER DEFAULT 0,
    embedding_similarity_matrix JSONB DEFAULT NULL,
    
    -- Status
    is_mece_compliant BOOLEAN DEFAULT FALSE,
    validation_method VARCHAR(50) DEFAULT 'hybrid', -- 'semantic', 'rule_based', 'hybrid'
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_mece_validations_execution ON mece_validations(gop_execution_id);
CREATE INDEX idx_mece_validations_principle ON mece_validations(principle_name);
CREATE INDEX idx_mece_validations_score ON mece_validations(mece_score DESC);

-- Knowledge Elements enhancement for consulting frameworks
ALTER TABLE knowledge_elements 
ADD COLUMN consulting_framework_tag BOOLEAN DEFAULT FALSE,
ADD COLUMN cache_priority DECIMAL(3,2) DEFAULT 0.5,
ADD COLUMN prompt_integration_guide TEXT DEFAULT NULL;

-- Index for consulting framework retrieval
CREATE INDEX idx_ke_consulting_framework ON knowledge_elements(consulting_framework_tag) WHERE consulting_framework_tag = TRUE;
CREATE INDEX idx_ke_cache_priority ON knowledge_elements(cache_priority DESC);

-- Circuit Breaker state tracking
CREATE TABLE circuit_breaker_states (
    id SERIAL PRIMARY KEY,
    service_name VARCHAR(100) NOT NULL,
    provider_name VARCHAR(50), -- 'gemini', 'openai', 'anthropic', etc.
    
    -- Circuit breaker state
    state VARCHAR(20) NOT NULL CHECK (state IN ('closed', 'open', 'half_open')),
    failure_count INTEGER DEFAULT 0,
    last_failure_time TIMESTAMP WITH TIME ZONE DEFAULT NULL,
    last_success_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Configuration
    failure_threshold INTEGER DEFAULT 3,
    timeout_duration_ms INTEGER DEFAULT 60000, -- 1 minute
    recovery_timeout_ms INTEGER DEFAULT 30000, -- 30 seconds
    
    -- Statistics
    total_requests INTEGER DEFAULT 0,
    total_failures INTEGER DEFAULT 0,
    total_successes INTEGER DEFAULT 0,
    average_response_time_ms INTEGER DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(service_name, provider_name)
);

CREATE INDEX idx_circuit_breaker_service ON circuit_breaker_states(service_name, provider_name);
CREATE INDEX idx_circuit_breaker_state ON circuit_breaker_states(state);

-- Consulting scenarios table for testing
CREATE TABLE consulting_scenarios (
    id SERIAL PRIMARY KEY,
    scenario_id VARCHAR(100) UNIQUE NOT NULL,
    scenario_name TEXT NOT NULL,
    scenario_type VARCHAR(50) NOT NULL, -- 'profitability', 'growth', 'market_entry', etc.
    
    -- Scenario data
    goal TEXT NOT NULL,
    context TEXT NOT NULL,
    complexity_level VARCHAR(20) DEFAULT 'medium' CHECK (complexity_level IN ('low', 'medium', 'high')),
    industry VARCHAR(100) DEFAULT NULL,
    
    -- Expected outcomes for testing
    expected_frameworks TEXT[] DEFAULT ARRAY[]::TEXT[],
    expected_mece_score DECIMAL(3,2) DEFAULT NULL,
    expected_tree_depth INTEGER DEFAULT NULL,
    expected_hypothesis_confidence DECIMAL(3,2) DEFAULT NULL,
    
    -- Test metadata
    is_synthetic BOOLEAN DEFAULT TRUE,
    privacy_compliant BOOLEAN DEFAULT TRUE,
    test_category VARCHAR(50) DEFAULT 'validation',
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_consulting_scenarios_type ON consulting_scenarios(scenario_type);
CREATE INDEX idx_consulting_scenarios_complexity ON consulting_scenarios(complexity_level);

-- Perplexity integration enhancement for consulting research
CREATE TABLE perplexity_research_cache (
    id SERIAL PRIMARY KEY,
    gop_execution_id INTEGER NOT NULL REFERENCES gop_executions(id) ON DELETE CASCADE,
    
    -- Research query
    research_query TEXT NOT NULL,
    research_type VARCHAR(50) DEFAULT 'strategic', -- 'strategic', 'market', 'competitive', 'financial'
    
    -- Perplexity response
    perplexity_response JSONB NOT NULL,
    sources_count INTEGER DEFAULT 0,
    citation_quality_score DECIMAL(3,2) DEFAULT NULL,
    
    -- Integration with consulting frameworks
    framework_relevance JSONB DEFAULT NULL, -- Which frameworks this supports
    hypothesis_support_level DECIMAL(3,2) DEFAULT NULL, -- How well it supports current hypothesis
    mece_category_mapping JSONB DEFAULT NULL, -- Which MECE categories this addresses
    
    -- Performance and caching
    response_time_ms INTEGER DEFAULT 0,
    cache_hit BOOLEAN DEFAULT FALSE,
    cache_expires_at TIMESTAMP WITH TIME ZONE DEFAULT NULL,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_perplexity_cache_execution ON perplexity_research_cache(gop_execution_id);
CREATE INDEX idx_perplexity_cache_query ON perplexity_research_cache(research_query);
CREATE INDEX idx_perplexity_cache_expires ON perplexity_research_cache(cache_expires_at);

-- Functions for ltree operations

-- Function to get all children of a node
CREATE OR REPLACE FUNCTION get_issue_tree_children(execution_id INTEGER, parent_path LTREE)
RETURNS TABLE(
    id INTEGER,
    path LTREE,
    title TEXT,
    node_type VARCHAR(50),
    mece_validation JSONB,
    depth_level INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        it.id,
        it.path,
        it.title,
        it.node_type,
        it.mece_validation,
        it.depth_level
    FROM issue_trees it
    WHERE it.gop_execution_id = execution_id
      AND it.path ~ (parent_path::text || '.*')::lquery
      AND it.path != parent_path
    ORDER BY it.path;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate MECE compliance for a tree
CREATE OR REPLACE FUNCTION calculate_tree_mece_score(execution_id INTEGER)
RETURNS DECIMAL(3,2) AS $$
DECLARE
    avg_score DECIMAL(3,2);
BEGIN
    SELECT AVG(
        COALESCE((mece_validation->>'overlap_score')::DECIMAL(3,2), 0.0) * 0.5 +
        COALESCE((mece_validation->>'coverage_score')::DECIMAL(3,2), 0.0) * 0.5
    ) INTO avg_score
    FROM issue_trees
    WHERE gop_execution_id = execution_id
      AND mece_validation IS NOT NULL;
    
    RETURN COALESCE(avg_score, 0.0);
END;
$$ LANGUAGE plpgsql;

-- Function to update circuit breaker state
CREATE OR REPLACE FUNCTION update_circuit_breaker_state(
    service VARCHAR(100),
    provider VARCHAR(50),
    success BOOLEAN,
    response_time_ms INTEGER DEFAULT NULL
)
RETURNS TEXT AS $$
DECLARE
    current_state TEXT;
    failure_count INT;
    threshold INT;
BEGIN
    -- Insert or update circuit breaker record
    INSERT INTO circuit_breaker_states (service_name, provider_name, total_requests)
    VALUES (service, provider, 1)
    ON CONFLICT (service_name, provider_name) 
    DO UPDATE SET
        total_requests = circuit_breaker_states.total_requests + 1,
        updated_at = NOW();
    
    -- Get current state
    SELECT state, failure_count, failure_threshold 
    INTO current_state, failure_count, threshold
    FROM circuit_breaker_states
    WHERE service_name = service AND provider_name = provider;
    
    IF success THEN
        -- Success: reset failure count, potentially close circuit
        UPDATE circuit_breaker_states SET
            failure_count = 0,
            last_success_time = NOW(),
            total_successes = total_successes + 1,
            average_response_time_ms = COALESCE(
                (average_response_time_ms * (total_requests - 1) + COALESCE(response_time_ms, 0)) / total_requests,
                0
            ),
            state = CASE 
                WHEN state = 'half_open' THEN 'closed'
                ELSE state
            END
        WHERE service_name = service AND provider_name = provider;
    ELSE
        -- Failure: increment count, potentially open circuit
        UPDATE circuit_breaker_states SET
            failure_count = failure_count + 1,
            last_failure_time = NOW(),
            total_failures = total_failures + 1,
            state = CASE 
                WHEN failure_count + 1 >= threshold THEN 'open'
                ELSE state
            END
        WHERE service_name = service AND provider_name = provider;
    END IF;
    
    -- Return new state
    SELECT state INTO current_state
    FROM circuit_breaker_states
    WHERE service_name = service AND provider_name = provider;
    
    RETURN current_state;
END;
$$ LANGUAGE plpgsql;

-- Views for consulting analytics

-- View for consulting execution performance
CREATE VIEW consulting_execution_summary AS
SELECT 
    ge.id,
    ge.goal,
    ge.analysis_mode,
    ge.execution_time_seconds,
    ce.consulting_frameworks_applied,
    ce.consulting_grade_score,
    ce.executive_readiness,
    calculate_tree_mece_score(ge.id) as tree_mece_score,
    (SELECT COUNT(*) FROM issue_trees WHERE gop_execution_id = ge.id) as issue_tree_node_count,
    (SELECT COUNT(*) FROM mece_validations WHERE gop_execution_id = ge.id AND is_mece_compliant = true) as mece_compliant_validations,
    ge.created_at
FROM gop_executions ge
LEFT JOIN consulting_executions ce ON ge.id = ce.gop_execution_id
WHERE ge.analysis_mode IN ('consulting_grade', 'consulting_lite');

-- View for MECE validation analytics
CREATE VIEW mece_validation_analytics AS
SELECT 
    principle_name,
    AVG(mece_score) as avg_mece_score,
    COUNT(*) as total_validations,
    COUNT(*) FILTER (WHERE is_mece_compliant = true) as compliant_count,
    AVG(validation_time_ms) as avg_validation_time_ms,
    MIN(created_at) as first_validation,
    MAX(created_at) as last_validation
FROM mece_validations
GROUP BY principle_name;

-- Insert initial circuit breaker configurations
INSERT INTO circuit_breaker_states (service_name, provider_name, state) VALUES 
('llm_service', 'gemini', 'closed'),
('llm_service', 'openai', 'closed'),
('llm_service', 'anthropic', 'closed'),
('perplexity_service', 'perplexity', 'closed')
ON CONFLICT (service_name, provider_name) DO NOTHING;

-- Grant permissions (adjust based on your user setup)
-- GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA public TO gce_user;
-- GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO gce_user;

COMMENT ON TABLE consulting_executions IS 'Hybrid storage for consulting-specific execution data';
COMMENT ON TABLE issue_trees IS 'Hierarchical issue tree storage using ltree for efficient querying';
COMMENT ON TABLE mece_validations IS 'Detailed MECE validation results for quality tracking';
COMMENT ON TABLE circuit_breaker_states IS 'Circuit breaker pattern implementation for service resilience';
COMMENT ON TABLE perplexity_research_cache IS 'Enhanced research caching with consulting framework integration';