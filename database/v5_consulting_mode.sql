-- V5 Consulting Mode Database Migration
-- =====================================
-- 
-- Adds consulting-grade analysis capabilities to the GOP Platform with:
-- - ltree extension for hierarchical Issue Tree decomposition
-- - MECE validation tracking and compliance scoring
-- - Circuit breaker state persistence for resilience
-- - Perplexity AI research caching for performance
-- - Real-time progress tracking for long-running executions
--
-- Based on McKinsey/BCG methodologies and industry best practices.

-- Enable ltree extension for hierarchical Issue Tree storage
CREATE EXTENSION IF NOT EXISTS ltree;

-- Consulting Executions Table
-- Tracks consulting-grade analysis sessions with detailed metrics
CREATE TABLE IF NOT EXISTS consulting_executions (
    execution_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id VARCHAR(100) NOT NULL,
    goal TEXT NOT NULL,
    analysis_mode VARCHAR(20) NOT NULL CHECK (analysis_mode IN ('consulting_grade', 'consulting_lite', 'standard')),
    
    -- Execution metadata
    start_time TIMESTAMPTZ DEFAULT NOW(),
    end_time TIMESTAMPTZ,
    execution_time_seconds INTEGER,
    total_principles_executed INTEGER DEFAULT 0,
    
    -- Quality metrics
    quality_score DECIMAL(3,2) DEFAULT 0.00,
    consulting_grade_score DECIMAL(3,2) DEFAULT 0.00,
    mece_compliance_score DECIMAL(3,2) DEFAULT 0.00,
    
    -- Framework application tracking
    frameworks_applied TEXT[] DEFAULT '{}',
    
    -- Results and deliverables
    final_deliverable JSONB,
    intermediate_results JSONB DEFAULT '{}',
    
    -- Status tracking
    status VARCHAR(20) DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'completed', 'failed', 'cancelled')),
    error_message TEXT,
    
    -- Audit fields
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Indexing for performance
    INDEX idx_consulting_executions_session_id (session_id),
    INDEX idx_consulting_executions_analysis_mode (analysis_mode),
    INDEX idx_consulting_executions_status (status),
    INDEX idx_consulting_executions_created_at (created_at)
);

-- Issue Trees Table
-- Stores hierarchical problem decomposition using ltree for efficient querying
CREATE TABLE IF NOT EXISTS issue_trees (
    tree_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id VARCHAR(100) NOT NULL,
    execution_id UUID REFERENCES consulting_executions(execution_id) ON DELETE CASCADE,
    
    -- Tree metadata
    root_question TEXT NOT NULL,
    goal_context TEXT,
    total_nodes INTEGER DEFAULT 0,
    max_depth INTEGER DEFAULT 0,
    mece_score DECIMAL(3,2) DEFAULT 0.00,
    
    -- Tree structure data
    tree_data JSONB NOT NULL, -- Full tree structure for complex queries
    
    -- Completion tracking
    completion_status VARCHAR(20) DEFAULT 'in_progress' CHECK (completion_status IN ('in_progress', 'complete', 'partial')),
    frameworks_applied TEXT[] DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Indexing
    INDEX idx_issue_trees_session_id (session_id),
    INDEX idx_issue_trees_execution_id (execution_id),
    INDEX idx_issue_trees_completion_status (completion_status)
);

-- Issue Tree Nodes Table
-- Individual nodes in the hierarchical decomposition with ltree path
CREATE TABLE IF NOT EXISTS issue_tree_nodes (
    node_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tree_id UUID REFERENCES issue_trees(tree_id) ON DELETE CASCADE,
    
    -- Hierarchical structure using ltree
    path ltree NOT NULL, -- e.g., '1.2.3' for third child of second child of first root
    parent_path ltree, -- Path of parent node
    level INTEGER NOT NULL DEFAULT 1,
    
    -- Node content
    title TEXT NOT NULL,
    description TEXT,
    node_type VARCHAR(50) DEFAULT 'question', -- question, hypothesis, evidence, recommendation
    
    -- Analysis content
    hypothesis TEXT,
    confidence_score DECIMAL(3,2),
    evidence TEXT[] DEFAULT '{}',
    
    -- MECE compliance
    mece_compliant BOOLEAN DEFAULT false,
    overlap_issues TEXT[],
    gap_analysis TEXT,
    
    -- Priority and status
    priority VARCHAR(10) DEFAULT 'medium' CHECK (priority IN ('high', 'medium', 'low')),
    completion_status VARCHAR(20) DEFAULT 'pending' CHECK (completion_status IN ('pending', 'in_progress', 'complete')),
    
    -- Metadata
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Indexing for ltree operations
    INDEX idx_issue_tree_nodes_tree_id (tree_id),
    INDEX idx_issue_tree_nodes_path (path),
    INDEX idx_issue_tree_nodes_parent_path (parent_path),
    INDEX idx_issue_tree_nodes_level (level),
    INDEX idx_issue_tree_nodes_priority (priority)
);

-- MECE Validations Table
-- Detailed Mutually Exclusive, Collectively Exhaustive validation results
CREATE TABLE IF NOT EXISTS mece_validations (
    validation_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id VARCHAR(100) NOT NULL,
    execution_id UUID REFERENCES consulting_executions(execution_id) ON DELETE CASCADE,
    tree_id UUID REFERENCES issue_trees(tree_id) ON DELETE CASCADE,
    
    -- Content being validated
    content_analyzed TEXT NOT NULL,
    analysis_level VARCHAR(50) DEFAULT 'category', -- category, subcategory, element
    
    -- MECE scores
    mece_score DECIMAL(3,2) NOT NULL DEFAULT 0.00,
    mutual_exclusivity_score DECIMAL(3,2) NOT NULL DEFAULT 0.00,
    collective_exhaustiveness_score DECIMAL(3,2) NOT NULL DEFAULT 0.00,
    
    -- Detailed analysis
    total_categories INTEGER DEFAULT 0,
    overlap_count INTEGER DEFAULT 0,
    gap_count INTEGER DEFAULT 0,
    confidence_level DECIMAL(3,2) DEFAULT 0.00,
    
    -- Validation details (stored as JSON for flexibility)
    categories JSONB DEFAULT '[]', -- Array of category objects with scores
    overlaps JSONB DEFAULT '[]', -- Array of overlap objects with severity
    gaps JSONB DEFAULT '[]', -- Array of gap objects with impact assessment
    recommendations JSONB DEFAULT '[]', -- Array of improvement recommendations
    
    -- Framework compliance
    framework_applied VARCHAR(100) DEFAULT 'MECE Principle',
    consulting_grade BOOLEAN DEFAULT false,
    
    -- Audit fields
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Indexing
    INDEX idx_mece_validations_session_id (session_id),
    INDEX idx_mece_validations_execution_id (execution_id),
    INDEX idx_mece_validations_tree_id (tree_id),
    INDEX idx_mece_validations_mece_score (mece_score),
    INDEX idx_mece_validations_consulting_grade (consulting_grade)
);

-- Circuit Breaker States Table
-- Persistence for circuit breaker patterns to maintain state across restarts
CREATE TABLE IF NOT EXISTS circuit_breaker_states (
    breaker_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_name VARCHAR(100) NOT NULL,
    provider_name VARCHAR(50) DEFAULT 'default',
    
    -- Circuit breaker state
    state VARCHAR(20) NOT NULL DEFAULT 'closed' CHECK (state IN ('closed', 'open', 'half_open')),
    failure_count INTEGER DEFAULT 0,
    
    -- Timing information
    last_failure_time TIMESTAMPTZ,
    last_success_time TIMESTAMPTZ,
    last_state_change TIMESTAMPTZ DEFAULT NOW(),
    
    -- Performance metrics
    total_requests BIGINT DEFAULT 0,
    total_failures BIGINT DEFAULT 0,
    total_successes BIGINT DEFAULT 0,
    average_response_time_ms DECIMAL(10,3) DEFAULT 0.000,
    
    -- Configuration
    failure_threshold INTEGER DEFAULT 5,
    success_threshold INTEGER DEFAULT 2,
    timeout_seconds INTEGER DEFAULT 60,
    
    -- Audit fields
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Unique constraint on service + provider combination
    UNIQUE(service_name, provider_name),
    
    -- Indexing
    INDEX idx_circuit_breaker_states_service (service_name),
    INDEX idx_circuit_breaker_states_state (state),
    INDEX idx_circuit_breaker_states_last_failure (last_failure_time)
);

-- Perplexity Research Cache Table
-- Caches Perplexity AI research results to avoid redundant API calls
CREATE TABLE IF NOT EXISTS perplexity_research_cache (
    cache_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Query identification
    query_hash VARCHAR(64) NOT NULL UNIQUE, -- SHA-256 hash of normalized query
    query_text TEXT NOT NULL,
    query_type VARCHAR(50) DEFAULT 'search', -- search, research, analysis
    
    -- Research results
    research_results JSONB NOT NULL,
    source_urls TEXT[],
    confidence_score DECIMAL(3,2),
    relevance_score DECIMAL(3,2),
    
    -- Usage tracking
    access_count INTEGER DEFAULT 1,
    last_accessed TIMESTAMPTZ DEFAULT NOW(),
    
    -- Cache management
    expires_at TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '7 days'),
    is_valid BOOLEAN DEFAULT true,
    
    -- Audit fields
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Indexing
    INDEX idx_perplexity_cache_hash (query_hash),
    INDEX idx_perplexity_cache_expires (expires_at),
    INDEX idx_perplexity_cache_valid (is_valid),
    INDEX idx_perplexity_cache_accessed (last_accessed)
);

-- GOP Principle Execution Log Table
-- Detailed logging of individual GOP principle executions for observability
CREATE TABLE IF NOT EXISTS gop_principle_executions (
    log_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    execution_id UUID REFERENCES consulting_executions(execution_id) ON DELETE CASCADE,
    session_id VARCHAR(100) NOT NULL,
    
    -- Principle identification
    principle_name VARCHAR(50) NOT NULL,
    principle_number INTEGER NOT NULL,
    principle_version VARCHAR(20) DEFAULT 'v4.1',
    
    -- Execution timing
    start_time TIMESTAMPTZ DEFAULT NOW(),
    end_time TIMESTAMPTZ,
    execution_time_ms INTEGER,
    
    -- Input/Output data
    input_context JSONB,
    output_result JSONB,
    
    -- Quality metrics
    principle_quality_score DECIMAL(3,2),
    tokens_used INTEGER,
    llm_provider VARCHAR(50),
    model_name VARCHAR(100),
    
    -- Special processing flags
    mece_validation_applied BOOLEAN DEFAULT false,
    issue_tree_generated BOOLEAN DEFAULT false,
    consulting_frameworks_used TEXT[] DEFAULT '{}',
    
    -- Status tracking
    status VARCHAR(20) DEFAULT 'completed' CHECK (status IN ('started', 'completed', 'failed', 'timeout')),
    error_message TEXT,
    
    -- Audit fields
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Indexing
    INDEX idx_gop_principle_executions_execution_id (execution_id),
    INDEX idx_gop_principle_executions_session_id (session_id),
    INDEX idx_gop_principle_executions_principle (principle_name),
    INDEX idx_gop_principle_executions_status (status),
    INDEX idx_gop_principle_executions_created_at (created_at)
);

-- Consulting Analytics View
-- Aggregated view for consulting performance analytics and reporting
CREATE OR REPLACE VIEW consulting_analytics AS
SELECT 
    ce.execution_id,
    ce.session_id,
    ce.analysis_mode,
    ce.execution_time_seconds,
    ce.quality_score,
    ce.consulting_grade_score,
    ce.mece_compliance_score,
    ce.status,
    ce.created_at::date as execution_date,
    
    -- Issue Tree metrics
    it.total_nodes,
    it.max_depth,
    it.mece_score as tree_mece_score,
    
    -- MECE validation metrics
    mv.mutual_exclusivity_score,
    mv.collective_exhaustiveness_score,
    mv.overlap_count,
    mv.gap_count,
    
    -- Framework usage
    array_length(ce.frameworks_applied, 1) as frameworks_count,
    ce.frameworks_applied,
    
    -- Principle execution stats
    (SELECT COUNT(*) FROM gop_principle_executions gpe WHERE gpe.execution_id = ce.execution_id) as principles_executed,
    (SELECT AVG(execution_time_ms) FROM gop_principle_executions gpe WHERE gpe.execution_id = ce.execution_id) as avg_principle_execution_ms,
    
    -- Performance classification
    CASE 
        WHEN ce.consulting_grade_score >= 0.90 THEN 'McKinsey Grade'
        WHEN ce.consulting_grade_score >= 0.80 THEN 'BCG Grade' 
        WHEN ce.consulting_grade_score >= 0.70 THEN 'Consulting Quality'
        ELSE 'Standard Analysis'
    END as performance_grade
    
FROM consulting_executions ce
LEFT JOIN issue_trees it ON ce.execution_id = it.execution_id
LEFT JOIN mece_validations mv ON ce.execution_id = mv.execution_id
WHERE ce.status = 'completed';

-- Update triggers for automatic timestamp management
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply update triggers to all tables with updated_at columns
CREATE TRIGGER update_consulting_executions_updated_at 
    BEFORE UPDATE ON consulting_executions 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_issue_trees_updated_at 
    BEFORE UPDATE ON issue_trees 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_issue_tree_nodes_updated_at 
    BEFORE UPDATE ON issue_tree_nodes 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_mece_validations_updated_at 
    BEFORE UPDATE ON mece_validations 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_circuit_breaker_states_updated_at 
    BEFORE UPDATE ON circuit_breaker_states 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_perplexity_research_cache_updated_at 
    BEFORE UPDATE ON perplexity_research_cache 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Seed data for testing (optional - remove in production)
INSERT INTO consulting_executions (
    session_id, 
    goal, 
    analysis_mode, 
    quality_score, 
    consulting_grade_score,
    frameworks_applied,
    status
) VALUES (
    'demo_session_001',
    'Sample consulting analysis for testing database schema',
    'consulting_grade',
    0.87,
    0.91,
    ARRAY['MECE Principle', 'Issue Tree Decomposition', 'Hypothesis-Driven Analysis'],
    'completed'
) ON CONFLICT DO NOTHING;

-- Create indexes for ltree path queries (optimized for Issue Tree navigation)
CREATE INDEX IF NOT EXISTS idx_issue_tree_nodes_path_gist ON issue_tree_nodes USING GIST (path);
CREATE INDEX IF NOT EXISTS idx_issue_tree_nodes_parent_path_gist ON issue_tree_nodes USING GIST (parent_path);

-- Performance optimization indexes for common queries
CREATE INDEX IF NOT EXISTS idx_consulting_executions_analysis_mode_status 
    ON consulting_executions (analysis_mode, status);
    
CREATE INDEX IF NOT EXISTS idx_consulting_executions_quality_scores 
    ON consulting_executions (quality_score, consulting_grade_score);

-- Comment documentation for schema understanding
COMMENT ON TABLE consulting_executions IS 'Tracks consulting-grade analysis sessions with quality metrics and framework application';
COMMENT ON TABLE issue_trees IS 'Hierarchical problem decomposition using McKinsey-style issue tree methodology';
COMMENT ON TABLE issue_tree_nodes IS 'Individual nodes in issue trees with ltree path structure for efficient querying';
COMMENT ON TABLE mece_validations IS 'Mutually Exclusive, Collectively Exhaustive validation results for structural analysis';
COMMENT ON TABLE circuit_breaker_states IS 'Circuit breaker pattern state persistence for system resilience';
COMMENT ON TABLE perplexity_research_cache IS 'Cache for Perplexity AI research results to optimize API usage';
COMMENT ON TABLE gop_principle_executions IS 'Detailed execution logs for individual GOP principles with timing and quality metrics';

COMMENT ON VIEW consulting_analytics IS 'Aggregated analytics view for consulting performance reporting and dashboard metrics';

-- Migration completion marker
INSERT INTO schema_migrations (version, description, applied_at) 
VALUES ('v5_consulting_mode', 'Consulting-grade analysis capabilities with ltree, MECE validation, circuit breakers', NOW())
ON CONFLICT (version) DO NOTHING;