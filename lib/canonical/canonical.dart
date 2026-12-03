/// Canonical Domain Architecture, Master Registries & Engine Umbrella Export for ORBIT.
///
/// Primary architectural point of reference:
/// local_reference/reference_centre/ORBIT_CANONICAL_REFERENCE.md
library;

// Models
export 'models/academic_models.dart';
export 'models/assessment_attempt_models.dart';
export 'models/budget_models.dart';
export 'models/candidate_models.dart';
export 'models/candidature_policy_models.dart';
export 'models/faculty_models.dart';
export 'models/organisational_assignments.dart';
export 'models/payment_policy_models.dart';
export 'models/programme_level_models.dart';
export 'models/programme_models.dart';
export 'models/stage_models.dart';
export 'models/subject_models.dart';
export 'models/supervision_models.dart';

// Registries & Resolvers
export 'registries/academic_registry.dart';
export 'registries/candidature_policy_registry.dart';
export 'registries/faculty_registry.dart';
export 'registries/organisational_assignment_resolver.dart';
export 'registries/payment_policy_registry.dart';
export 'registries/programme_level_registry.dart';
export 'registries/programme_registry.dart';
export 'registries/research_stage_registry.dart';
export 'registries/subject_registry.dart';

// Engine
export 'engine/semester_engine.dart';

// Phase 2B Services
export 'services/supervision_resolver.dart';
export 'services/workflow_relationship_resolver.dart';
export 'services/analytics_scope_resolver.dart';
export 'services/canonical_compatibility_adapter.dart';

