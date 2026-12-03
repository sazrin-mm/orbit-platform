/// Domain models and canonical templates for ORBIT configuration-driven rubrics.
///
/// Built from authoritative documentary references:
/// - `quantitative research Proposal Defense Rubric.xlsx` (13 criteria · 100 pts)
/// - `quantitative research Viva Voce Rubric.xlsx` (15 criteria · 100 pts)
/// - `Qualitative Research Rubric Assessment.docx` (30 sub-criteria · 100 pts)
library;

enum RubricRatingLevel {
  excellent(4, 'EXCELLENT', 'Level 4'),
  good(3, 'GOOD', 'Level 3'),
  fair(2, 'FAIR', 'Level 2'),
  poor(1, 'POOR', 'Level 1'),
  unsatisfactory(0, 'UNSATISFACTORY', 'Level 0');

  const RubricRatingLevel(this.value, this.label, this.shortCode);
  final int value;
  final String label;
  final String shortCode;
}

class RubricCriterion {
  const RubricCriterion({
    required this.id,
    required this.number,
    required this.name,
    required this.weight,
    this.clo = 'CLO1',
    this.chapter,
    required this.descriptors,
  });

  final String id;
  final double number;
  final String name;
  final double weight;
  final String clo;
  final String? chapter;
  final Map<int, String> descriptors;

  String getDescriptor(int score) => descriptors[score] ?? 'No descriptor provided.';
  double get maxScore => weight * 4.0;
}

class RubricOutcomeMapping {
  const RubricOutcomeMapping({
    this.minorThreshold = 69.5,
    this.majorThreshold = 49.5,
    this.resubmissionThreshold = 0.0,
    this.noCorrectionThreshold,
    this.isNoCorrectionThresholdConfirmed = false,
  });

  final double minorThreshold;
  final double majorThreshold;
  final double resubmissionThreshold;
  final double? noCorrectionThreshold;
  final bool isNoCorrectionThresholdConfirmed;

  String evaluateOutcome(double totalScore) {
    if (noCorrectionThreshold != null &&
        isNoCorrectionThresholdConfirmed &&
        totalScore >= noCorrectionThreshold!) {
      return 'Passed without corrections';
    }
    if (totalScore >= minorThreshold) {
      return 'Minor Corrections (up to 3 months)';
    }
    if (totalScore >= majorThreshold) {
      return 'Major Corrections (up to 6 months)';
    }
    return 'Resubmission (within 12 months)';
  }
}

class RubricTemplate {
  const RubricTemplate({
    required this.id,
    required this.formCode,
    required this.version,
    required this.title,
    required this.subtitle,
    required this.criteria,
    this.totalWeight = 25.0,
    this.outcomeMapping = const RubricOutcomeMapping(),
  });

  final String id;
  final String formCode;
  final String version;
  final String title;
  final String subtitle;
  final List<RubricCriterion> criteria;
  final double totalWeight;
  final RubricOutcomeMapping outcomeMapping;

  double get maxPossibleScore => totalWeight * 4.0;
}

class RubricAssessment {
  RubricAssessment({
    required this.templateId,
    Map<String, int>? scores,
    Map<String, String>? comments,
    this.overallComments,
    this.assessorName,
    this.candidateId,
    this.candidateName,
    this.submittedAt,
    this.isLocked = false,
  })  : scores = scores ?? {},
        comments = comments ?? {};

  final String templateId;
  final Map<String, int> scores;
  final Map<String, String> comments;
  String? overallComments;
  String? assessorName;
  String? candidateId;
  String? candidateName;
  DateTime? submittedAt;
  bool isLocked;

  int? getScore(String criterionId) => scores[criterionId];

  void setScore(String criterionId, int score) {
    if (isLocked) return;
    scores[criterionId] = score;
  }

  String? getComment(String criterionId) => comments[criterionId];

  void setComment(String criterionId, String text) {
    if (isLocked) return;
    comments[criterionId] = text;
  }

  double calculateTotalScore(RubricTemplate template) {
    double total = 0.0;
    for (final criterion in template.criteria) {
      final rating = scores[criterion.id] ?? 0;
      total += criterion.weight * rating;
    }
    return total;
  }

  double calculateCompletionPercentage(RubricTemplate template) {
    if (template.criteria.isEmpty) return 0.0;
    final answered = template.criteria.where((c) => scores.containsKey(c.id)).length;
    return answered / template.criteria.length;
  }

  bool isComplete(RubricTemplate template) {
    return template.criteria.every((c) => scores.containsKey(c.id));
  }

  List<String> getIncompleteCriteriaNames(RubricTemplate template) {
    return template.criteria
        .where((c) => !scores.containsKey(c.id))
        .map((c) => 'Item ${c.number.toString().replaceAll(RegExp(r'\.0$'), '')}: ${c.name}')
        .toList();
  }
}

/// Authoritative OUM Rubric Templates repository
class OumRubricTemplates {
  /// 1. Quantitative Proposal Defense Rubric (13 criteria · Total weight 25.0 · Max score 100)
  /// Source: `quantitative research Proposal Defense Rubric.xlsx`
  static const RubricTemplate proposalDefenseQuantitative = RubricTemplate(
    id: 'oum_rubric_pd_quant_v1',
    formCode: 'PGR11-1-RUBRIC',
    version: '2026.1-QUANT',
    title: 'Proposal Defense Assessment Rubric (Quantitative)',
    subtitle: 'Authoritative 13-Criterion Weighted Rubric (Total Weight: 25.0 · Max Score: 100.0)',
    totalWeight: 25.0,
    criteria: [
      RubricCriterion(
        id: 'pd_crit_1',
        number: 1.0,
        name: 'THESIS TITLE',
        weight: 1.0,
        descriptors: {
          4: 'Clear and detailed title that reflects the focus of the study, revealing adequate information about the variables, subjects & research setting.',
          3: 'Clear and adequate title that reflects the focus of the study, revealing adequate information about the variables, subjects & research setting.',
          2: 'Clear but brief title that reflects the focus of the study, revealing adequate information about the variables, subjects & research setting.',
          1: 'Vague title that reflects the focus of the study, revealing adequate information about the variables, subjects & research setting.',
          0: 'No title was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_2',
        number: 2.0,
        name: 'BACKGROUND OF THE STUDY',
        weight: 2.0,
        descriptors: {
          4: 'Clear and detailed background information is very relevant and provides a very clear lead-in to the research problem.',
          3: 'Clear and adequate background information is relevant and provides a clear lead-in to the research problem.',
          2: 'Clear but brief background information is fairly relevant and provides a fairly clear lead-in to the research problem.',
          1: 'Vague background information is less relevant and provides a not clear lead-in to the research problem.',
          0: 'No background of the study was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_3',
        number: 3.0,
        name: 'RESEARCH PROBLEM',
        weight: 2.0,
        descriptors: {
          4: 'Very clear and detailed research problem and sources of problem was highlighted.',
          3: 'Clear and adequate research problem and sources of problem was highlighted.',
          2: 'Clear but brief research problem and sources of problem was highlighted.',
          1: 'Vague research problem and sources of problem was highlighted.',
          0: 'No research problem was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_4',
        number: 4.0,
        name: 'RESEARCH QUESTIONS',
        weight: 2.0,
        descriptors: {
          4: 'Very clear and detailed research questions were developed.',
          3: 'Clear and adequate research questions were developed.',
          2: 'Clear but brief research questions were developed.',
          1: 'Vague research questions were developed.',
          0: 'No research question was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_5',
        number: 5.0,
        name: 'RESEARCH OBJECTIVES',
        weight: 1.0,
        descriptors: {
          4: 'Very clear and detailed research objectives were developed.',
          3: 'Clear and adequate research objectives were developed.',
          2: 'Clear but brief research objectives were developed.',
          1: 'Vague research objectives were developed.',
          0: 'No research objective was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_6',
        number: 6.0,
        name: 'RESEARCH HYPOTHESES',
        weight: 2.0,
        descriptors: {
          4: 'Very clear and detailed research hypotheses were developed.',
          3: 'Clear and adequate research hypotheses were developed.',
          2: 'Clear but brief research hypotheses were developed.',
          1: 'Vague research hypotheses were developed.',
          0: 'No research hypotheses were given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_7',
        number: 7.0,
        name: 'SIGNIFICANCE OF THE STUDY',
        weight: 1.0,
        descriptors: {
          4: 'Very clear and detailed explanation of who will benefit from the study and how those parties will benefit it.',
          3: 'Clear and adequate explanation of who will benefit from the study and how those parties will benefit it.',
          2: 'Clear but brief explanation of who will benefit from the study and how those parties will benefit it.',
          1: 'Vague explanation of who will benefit from the study and how those parties will benefit it.',
          0: 'No significance of the study was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_8',
        number: 8.0,
        name: 'DEFINITION OF KEY TERMS',
        weight: 1.0,
        descriptors: {
          4: '7-10 definitions of key terms were given.',
          3: '4-6 definitions of key terms were given.',
          2: '2-3 definitions of key terms were given.',
          1: '1 definition of key term was given.',
          0: 'No definition of key term was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_9',
        number: 9.0,
        name: 'OPERATIONALIZATION OF VARIABLES',
        weight: 3.0,
        descriptors: {
          4: 'Very clear and detailed explanation of the definition of variables.',
          3: 'Clear and adequate explanation of the definition of variables.',
          2: 'Clear but brief explanation of the definition of variables.',
          1: 'Vague explanation of the definition of variables.',
          0: 'No definition of variables was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_10',
        number: 10.0,
        name: 'HYPOTHESES DEVELOPMENT',
        weight: 3.0,
        descriptors: {
          4: 'Very clear and detailed explanation of the relationship among the variables.',
          3: 'Clear and adequate explanation of the relationship among the variables.',
          2: 'Clear but brief explanation of the relationship among the variables.',
          1: 'Vague explanation of the relationship among the variables.',
          0: 'No explanation of the relationship among the variables was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_11',
        number: 11.0,
        name: 'RESEARCH FRAMEWORK',
        weight: 2.0,
        descriptors: {
          4: 'Developed a coherent and fully justified conceptual / theoretical framework to underpin the research undertaken.',
          3: 'Developed a clear, appropriate, and justified conceptual / theoretical framework for the research.',
          2: 'A conceptual / theoretical framework is clear but briefly stated, complete, or justified.',
          1: 'A conceptual / theoretical framework is not clearly stated, complete, or justified.',
          0: 'No research framework was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_12',
        number: 12.0,
        name: 'METHODOLOGY',
        weight: 4.0,
        descriptors: {
          4: 'Very clear and detailed research design that is capable of addressing all the research questions, with very clear description of research sample, sampling techniques, data collection procedures and methods of data analysis.',
          3: 'Clear and adequate research design that is capable of addressing all the research questions, with adequate description of research sample, sampling techniques, data collection procedures and methods of data analysis.',
          2: 'Clear but brief research design that is capable of addressing all the research questions, with brief description of research sample, sampling techniques, data collection procedures and methods of data analysis.',
          1: 'Vague research design that is capable of addressing all the research questions, with unclear description of research sample, sampling techniques, data collection procedures and methods of data analysis.',
          0: 'No methodology was given.',
        },
      ),
      RubricCriterion(
        id: 'pd_crit_13',
        number: 13.0,
        name: 'OVERALL PRESENTATION',
        weight: 1.0,
        descriptors: {
          4: 'The abstract concisely summarizes the study with all essential points included. Presentation format including graphics demonstrates author’s attention to detail, neatness, care, and logical chapter sequencing.',
          3: 'The abstract summarizes the study with some essential points missing. Presentation format including graphics is acceptable and chapters are organized with logical sequencing.',
          2: 'The abstract summarizes the study with lifting sentences from report. Presentation format is fairly acceptable and chapters are loosely organized.',
          1: 'Vague abstract with irrelevant sentences. Graphics not suitable and chapter organization loosely structured.',
          0: 'The abstract is missing or inaccurate. Messy presentation format and disorganized chapters.',
        },
      ),
    ],
  );

  /// 2. Quantitative Viva Voce Rubric (15 criteria · Total weight 25.0 · Max score 100)
  /// Source: `quantitative research Viva Voce Rubric.xlsx`
  static const RubricTemplate vivaVoceQuantitative = RubricTemplate(
    id: 'oum_rubric_viva_quant_v1',
    formCode: 'PGR09-RUBRIC',
    version: '2026.1-QUANT',
    title: 'Viva Voce Doctoral Examination Rubric (Quantitative)',
    subtitle: 'Authoritative 15-Criterion Weighted Rubric (Total Weight: 25.0 · Max Score: 100.0)',
    totalWeight: 25.0,
    criteria: [
      RubricCriterion(
        id: 'viva_crit_1',
        number: 1.0,
        name: 'THESIS TITLE',
        weight: 0.5,
        descriptors: {
          4: 'Clear and detailed title that reflects the focus of the study, revealing adequate information about variables, subjects & research setting.',
          3: 'Clear and adequate title that reflects the focus of the study, revealing adequate information about variables, subjects & research setting.',
          2: 'Clear but brief title that reflects the focus of the study, revealing adequate information about variables, subjects & research setting.',
          1: 'Vague title that reflects the focus of the study, revealing adequate information about variables, subjects & research setting.',
          0: 'No title was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_2',
        number: 2.0,
        name: 'BACKGROUND OF THE STUDY',
        weight: 1.0,
        descriptors: {
          4: 'Clear and detailed background information is very relevant and provides a very clear lead-in to the research problem.',
          3: 'Clear and adequate background information is relevant and provides a clear lead-in to the research problem.',
          2: 'Clear but brief background information is fairly relevant and provides a fairly clear lead-in to the research problem.',
          1: 'Vague background information is less relevant and provides a not clear lead-in to the research problem.',
          0: 'No background of the study was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_3',
        number: 3.0,
        name: 'RESEARCH PROBLEM',
        weight: 1.0,
        descriptors: {
          4: 'Very clear and detailed research problem and sources of problem was highlighted.',
          3: 'Clear and adequate research problem and sources of problem was highlighted.',
          2: 'Clear but brief research problem and sources of problem was highlighted.',
          1: 'Vague research problem and sources of problem was highlighted.',
          0: 'No research problem was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_4',
        number: 4.0,
        name: 'RESEARCH QUESTIONS',
        weight: 1.0,
        descriptors: {
          4: 'Very clear and detailed research questions were developed.',
          3: 'Clear and adequate research questions were developed.',
          2: 'Clear but brief research questions were developed.',
          1: 'Vague research questions were developed.',
          0: 'No research question was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_5',
        number: 5.0,
        name: 'RESEARCH OBJECTIVES',
        weight: 1.0,
        descriptors: {
          4: 'Very clear and detailed research objectives were developed.',
          3: 'Clear and adequate research objectives were developed.',
          2: 'Clear but brief research objectives were developed.',
          1: 'Vague research objectives were developed.',
          0: 'No research objective was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_6',
        number: 6.0,
        name: 'RESEARCH HYPOTHESES',
        weight: 2.0,
        descriptors: {
          4: 'Very clear and detailed research hypotheses were developed.',
          3: 'Clear and adequate research hypotheses were developed.',
          2: 'Clear but brief research hypotheses were developed.',
          1: 'Vague research hypotheses were developed.',
          0: 'No research hypotheses were given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_7',
        number: 7.0,
        name: 'SIGNIFICANCE OF THE STUDY',
        weight: 1.0,
        descriptors: {
          4: 'Very clear and detailed explanation of who will benefit from the study and how those parties will benefit it.',
          3: 'Clear and adequate explanation of who will benefit from the study and how those parties will benefit it.',
          2: 'Clear but brief explanation of who will benefit from the study and how those parties will benefit it.',
          1: 'Vague explanation of who will benefit from the study and how those parties will benefit it.',
          0: 'No significance of the study was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_8',
        number: 8.0,
        name: 'DEFINITION OF KEY TERMS',
        weight: 1.0,
        descriptors: {
          4: '7-10 definitions of key terms were given.',
          3: '4-6 definitions of key terms were given.',
          2: '2-3 definitions of key terms were given.',
          1: '1 definition of key term was given.',
          0: 'No definition of key term was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_9',
        number: 9.0,
        name: 'OPERATIONALIZATION OF VARIABLES',
        weight: 2.0,
        descriptors: {
          4: 'Very clear and detailed explanation of the definition of variables.',
          3: 'Clear and adequate explanation of the definition of variables.',
          2: 'Clear but brief explanation of the definition of variables.',
          1: 'Vague explanation of the definition of variables.',
          0: 'No definition of variables was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_10',
        number: 10.0,
        name: 'HYPOTHESES DEVELOPMENT',
        weight: 2.0,
        descriptors: {
          4: 'Very clear and detailed explanation of the relationship among the variables.',
          3: 'Clear and adequate explanation of the relationship among the variables.',
          2: 'Clear but brief explanation of the relationship among the variables.',
          1: 'Vague explanation of the relationship among the variables.',
          0: 'No explanation of the relationship among the variables was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_11',
        number: 11.0,
        name: 'RESEARCH FRAMEWORK',
        weight: 1.0,
        descriptors: {
          4: 'Developed a coherent and fully justified conceptual / theoretical framework to underpin the research undertaken.',
          3: 'Developed a clear, appropriate, and justified conceptual / theoretical framework for the research.',
          2: 'A conceptual / theoretical framework is clear but briefly stated, complete, or justified.',
          1: 'A conceptual / theoretical framework is not clearly stated, complete, or justified.',
          0: 'No research framework was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_12',
        number: 12.0,
        name: 'METHODOLOGY',
        weight: 4.0,
        descriptors: {
          4: 'Very clear and detailed research design that is capable of addressing all research questions, with very clear description of sample, sampling techniques, data collection procedures and methods of analysis.',
          3: 'Clear and adequate research design capable of addressing all research questions, with adequate description of sample, sampling techniques, data collection procedures and methods of analysis.',
          2: 'Clear but brief research design capable of addressing all research questions, with brief description of sample, sampling techniques, data collection procedures and methods of analysis.',
          1: 'Vague research design with unclear description of sample, sampling techniques, data collection procedures and analysis.',
          0: 'No methodology was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_13',
        number: 13.0,
        name: 'DATA ANALYSIS',
        weight: 3.0,
        descriptors: {
          4: 'Very clear data analysis based on the proposed methodology and applied the right data analysis techniques and statistical tools.',
          3: 'Clear and adequate data analysis based on the proposed methodology and applied the right data analysis techniques and statistical tools.',
          2: 'Clear but brief data analysis based on the proposed methodology and applied the right data analysis techniques and statistical tools.',
          1: 'Vague data analysis based on the proposed methodology and applied data analysis techniques and statistical tools.',
          0: 'No data analysis was given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_14',
        number: 14.0,
        name: 'DISCUSSION & CONCLUSION',
        weight: 3.0,
        descriptors: {
          4: 'Very clear and detailed discussion of research questions, objectives, hypotheses, implications, recommendations, and directions for future research carefully drawn from findings.',
          3: 'Clear and detailed discussion of research questions, objectives, hypotheses, implications, recommendations, and directions for future research carefully drawn from findings.',
          2: 'Clear but brief discussion of research questions, objectives, hypotheses, implications, recommendations, and future research directions.',
          1: 'Vague discussion of research questions, objectives, hypotheses, implications, recommendations, and directions for future research.',
          0: 'No discussion & conclusion were given.',
        },
      ),
      RubricCriterion(
        id: 'viva_crit_15',
        number: 15.0,
        name: 'OVERALL PRESENTATION',
        weight: 1.5,
        descriptors: {
          4: 'The abstract concisely summarizes the study with all essential points included. Presentation format including graphics demonstrates attention to detail, neatness, and logical chapter sequencing.',
          3: 'The abstract summarizes the study with some essential points missing. Presentation format including graphics is acceptable and chapters are organized with logical sequencing.',
          2: 'The abstract summarizes the study with lifting sentences from report. Presentation format is fairly acceptable and chapters are loosely organized.',
          1: 'Vague abstract with irrelevant sentences. Graphics not suitable and chapter organization loosely structured.',
          0: 'The abstract is missing or inaccurate. Messy presentation format and disorganized chapters.',
        },
      ),
    ],
  );

  /// 3. Qualitative Research Assessment Rubric (30 sub-criteria across Chapters 1-5 & All Chapters)
  /// Source: `Qualitative Research Rubric Assessment.docx`
  static const RubricTemplate qualitativeResearch = RubricTemplate(
    id: 'oum_rubric_qualitative_v1',
    formCode: 'PGR-QUALITATIVE-RUBRIC',
    version: '2026.1-QUAL',
    title: 'Qualitative Research Assessment Rubric',
    subtitle: 'Comprehensive 30-Dimension Qualitative Rubric across Chapters 1–5 & Thesis Presentation',
    totalWeight: 25.0,
    criteria: [
      RubricCriterion(
        id: 'qual_c1_1',
        number: 1.1,
        name: 'Title & Abstract',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 0.50,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Title is concise, precise, informative and reflects context/methodology. Abstract provides clear, comprehensive summary.',
          3: 'Title is clear and relevant with minor limitations in precision. Abstract adequately summarises major components.',
          2: 'Title generally reflects study but may be broad. Abstract provides basic summary lacking sufficient clarity.',
          1: 'Title is vague or misleading. Abstract is incomplete or poorly organised.',
          0: 'No title or abstract provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c1_2',
        number: 1.2,
        name: 'Background to the Study',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 1.25,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Critically and comprehensively discusses research context, issues and significance with strong supporting evidence.',
          3: 'Discusses research context clearly with good supporting evidence.',
          2: 'Provides basic description with limited critical discussion.',
          1: 'Background is unclear, poorly developed or lacks relevance.',
          0: 'No background provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c1_3',
        number: 1.3,
        name: 'Problem Statement',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 1.25,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Clearly identifies a significant research problem and establishes a convincing research gap.',
          3: 'Identifies research problem and gap with adequate justification.',
          2: 'States problem but justification and gap are limited.',
          1: 'Problem statement is vague, weak or lacks a research gap.',
          0: 'No problem statement provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c1_4',
        number: 1.4,
        name: 'Research Objectives & Questions',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 0.75,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Objectives and questions are clear, coherent, measurable and fully aligned.',
          3: 'Objectives and questions are generally clear and aligned.',
          2: 'Objectives and questions are partially aligned or lack clarity.',
          1: 'Objectives and questions are unclear or inconsistent.',
          0: 'No objectives/questions provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c1_5',
        number: 1.5,
        name: 'Significance of the Study',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 0.50,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Critically and comprehensively explains theoretical, practical, and societal significance with substantial contributions.',
          3: 'Explains significance clearly with relevant theoretical and practical contributions.',
          2: 'Provides general explanation of significance but lacks depth or critical discussion.',
          1: 'Significance is unclear, poorly justified or fails to demonstrate contribution.',
          0: 'No significance provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c1_6',
        number: 1.6,
        name: 'Scope of the Study',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 0.25,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Clearly defines boundaries of study (participants, setting, context, themes) with strong justification.',
          3: 'Defines scope clearly with adequate explanation of study boundaries.',
          2: 'Provides basic description of scope but lacks clarity or justification.',
          1: 'Scope is vague, incomplete or inconsistent with objectives.',
          0: 'No scope provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c1_7',
        number: 1.7,
        name: 'Conceptual & Operational Definitions',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 0.25,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'All key concepts defined using authoritative recent sources. Operational definitions explain interpretation and eliminate ambiguity.',
          3: 'Most key concepts clearly defined with appropriate scholarly support. Minor inconsistencies do not affect understanding.',
          2: 'Only some concepts defined with limited support. Operational definitions incomplete or vague.',
          1: 'Key concepts poorly defined, unsupported or absent.',
          0: 'No definitions provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c1_8',
        number: 1.8,
        name: 'Chapter 1 Summary',
        chapter: 'CHAPTER 1: Introduction (20%)',
        weight: 0.25,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Provides concise and insightful summary.',
          3: 'Summarises chapter adequately.',
          2: 'Basic summary with limited synthesis.',
          1: 'Summary is weak or missing.',
          0: 'No summary provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c2_1',
        number: 2.1,
        name: 'Theoretical Background',
        chapter: 'CHAPTER 2: Literature Review (25%)',
        weight: 1.25,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Critically evaluates theories with strong justification and relevance to the study.',
          3: 'Evaluates theories adequately with good explanation.',
          2: 'Describes theories with limited critical evaluation.',
          1: 'Weak theoretical discussion or inappropriate theories used.',
          0: 'No theoretical background provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c2_2',
        number: 2.2,
        name: 'Review of Previous Studies',
        chapter: 'CHAPTER 2: Literature Review (25%)',
        weight: 2.50,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Critically synthesises extensive empirical literature and identifies major themes and issues.',
          3: 'Synthesises relevant literature with some critical discussion.',
          2: 'Mostly descriptive review with limited synthesis.',
          1: 'Literature review is superficial or lacks relevance.',
          0: 'No literature review provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c2_3',
        number: 2.3,
        name: 'Literature Gap',
        chapter: 'CHAPTER 2: Literature Review (25%)',
        weight: 1.00,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Clearly identifies a significant and well-justified research gap.',
          3: 'Identifies a research gap with adequate justification.',
          2: 'Research gap is mentioned but weakly justified.',
          1: 'Research gap is unclear or absent.',
          0: 'No literature gap provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c2_4',
        number: 2.4,
        name: 'Conceptual Framework',
        chapter: 'CHAPTER 2: Literature Review (25%)',
        weight: 1.00,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Develops coherent framework strongly grounded in theory and literature.',
          3: 'Framework is relevant and adequately justified.',
          2: 'Framework is basic with limited justification.',
          1: 'Framework is weak, unclear or absent.',
          0: 'No framework provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c2_5',
        number: 2.5,
        name: 'Chapter 2 Summary',
        chapter: 'CHAPTER 2: Literature Review (25%)',
        weight: 0.50,
        clo: 'CLO1 (45%)',
        descriptors: {
          4: 'Provides concise and insightful summary.',
          3: 'Summarises chapter adequately.',
          2: 'Basic summary with limited synthesis.',
          1: 'Summary is weak or missing.',
          0: 'No summary provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c3_1',
        number: 3.1,
        name: 'Research Philosophy',
        chapter: 'CHAPTER 3: Methodology (25%)',
        weight: 0.70,
        clo: 'CLO2 (25%)',
        descriptors: {
          4: 'Clearly explains and justifies philosophical stance with excellent alignment to the study.',
          3: 'Explains philosophy adequately with appropriate justification.',
          2: 'Basic explanation with limited justification.',
          1: 'Philosophy is unclear or inappropriate.',
          0: 'No research philosophy provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c3_2',
        number: 3.2,
        name: 'Research Design',
        chapter: 'CHAPTER 3: Methodology (25%)',
        weight: 1.25,
        clo: 'CLO2 (25%)',
        descriptors: {
          4: 'Research design is highly appropriate and rigorously justified.',
          3: 'Appropriate design with adequate justification.',
          2: 'Design is acceptable but lacks strong rationale.',
          1: 'Inappropriate or poorly explained design.',
          0: 'No research design provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c3_3',
        number: 3.3,
        name: 'Participants & Sampling Strategy',
        chapter: 'CHAPTER 3: Methodology (25%)',
        weight: 1.00,
        clo: 'CLO2 (25%)',
        descriptors: {
          4: 'Sampling is clearly justified and appropriate for study objectives.',
          3: 'Sampling is appropriate with adequate explanation.',
          2: 'Sampling explanation is basic or limited.',
          1: 'Sampling strategy is unclear or inappropriate.',
          0: 'No sampling strategy provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c3_4',
        number: 3.4,
        name: 'Data Collection Procedures',
        chapter: 'CHAPTER 3: Methodology (25%)',
        weight: 1.25,
        clo: 'CLO2 (25%)',
        descriptors: {
          4: 'Procedures are systematic, rigorous and clearly documented.',
          3: 'Procedures are appropriate and adequately described.',
          2: 'Procedures are described but lack detail.',
          1: 'Procedures are unclear or poorly designed.',
          0: 'No data collection procedures provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c3_5',
        number: 3.5,
        name: 'Data Analysis Procedures',
        chapter: 'CHAPTER 3: Methodology (25%)',
        weight: 1.25,
        clo: 'CLO2 (25%)',
        descriptors: {
          4: 'Thematic analysis procedures are clearly explained and rigorously justified.',
          3: 'Analysis procedures are adequately described.',
          2: 'Analysis is basic with limited explanation.',
          1: 'Data analysis procedures are unclear or inappropriate.',
          0: 'No data analysis procedures provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c3_6',
        number: 3.6,
        name: 'Trustworthiness & Ethical Considerations',
        chapter: 'CHAPTER 3: Methodology (25%)',
        weight: 0.75,
        clo: 'CLO2 (25%)',
        descriptors: {
          4: 'Demonstrates comprehensive strategies for trustworthiness and ethics.',
          3: 'Demonstrates appropriate ethical and trustworthiness measures.',
          2: 'Limited discussion of ethics and trustworthiness.',
          1: 'Ethics and trustworthiness poorly addressed or absent.',
          0: 'No trustworthiness/ethical considerations provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c4_1',
        number: 4.1,
        name: 'Data Management',
        chapter: 'CHAPTER 4: Findings (15%)',
        weight: 0.50,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Data is systematically organised, managed and documented.',
          3: 'Data is well organised with minor limitations.',
          2: 'Data management is adequate but lacks consistency.',
          1: 'Data is poorly organised or inadequately managed.',
          0: 'No data management provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c4_2',
        number: 4.2,
        name: 'Open Coding',
        chapter: 'CHAPTER 4: Findings (15%)',
        weight: 0.75,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Codes are systematically generated, clearly labelled and supported by evidence.',
          3: 'Coding is systematic with adequate evidence.',
          2: 'Coding is basic and inconsistently applied.',
          1: 'Coding process is weak, unclear or inaccurate.',
          0: 'No open coding provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c4_3',
        number: 4.3,
        name: 'Theme Development',
        chapter: 'CHAPTER 4: Findings (15%)',
        weight: 1.00,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Themes and subthemes are coherent, meaningful and strongly grounded in data.',
          3: 'Themes are relevant and adequately developed.',
          2: 'Themes are identified but weakly developed.',
          1: 'Themes are unclear, unsupported or absent.',
          0: 'No theme development provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c4_4',
        number: 4.4,
        name: 'Presentation of Findings',
        chapter: 'CHAPTER 4: Findings (15%)',
        weight: 0.75,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Findings are clearly presented using themes, quotations, tables and figures effectively.',
          3: 'Findings are clearly presented with adequate supporting evidence.',
          2: 'Findings are presented but lack clarity or sufficient evidence.',
          1: 'Findings are poorly presented or difficult to understand.',
          0: 'No presentation of findings provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c4_5',
        number: 4.5,
        name: 'Interpretation of Findings',
        chapter: 'CHAPTER 4: Findings (15%)',
        weight: 0.75,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Provides insightful interpretations directly linked to research questions and themes.',
          3: 'Interprets findings appropriately with good linkage.',
          2: 'Interpretation is basic with limited insight.',
          1: 'Interpretation is weak or unsupported.',
          0: 'No interpretation provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c5_1',
        number: 5.1,
        name: 'Discussion of Findings',
        chapter: 'CHAPTER 5: Discussion & Conclusion (15%)',
        weight: 1.25,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Critically discusses findings in relation to objectives, themes and questions with strong scholarly insight.',
          3: 'Discusses findings clearly with appropriate linkage.',
          2: 'Discussion is descriptive with limited critical insight.',
          1: 'Discussion is weak, unclear or disconnected from findings.',
          0: 'No discussion provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c5_2',
        number: 5.2,
        name: 'Integration with Theory & Literature',
        chapter: 'CHAPTER 5: Discussion & Conclusion (15%)',
        weight: 1.00,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Integrates findings effectively with theories and previous studies to generate meaningful insights.',
          3: 'Good integration with theory and literature.',
          2: 'Limited integration and critical discussion.',
          1: 'Minimal or no integration with theory and literature.',
          0: 'No integration provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c5_3',
        number: 5.3,
        name: 'Contributions of the Study',
        chapter: 'CHAPTER 5: Discussion & Conclusion (15%)',
        weight: 0.50,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Demonstrates significant theoretical and practical contributions to the field.',
          3: 'Demonstrates relevant contributions with adequate explanation.',
          2: 'Contributions are identified but limited in scope.',
          1: 'Contributions are unclear or absent.',
          0: 'No contributions provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c5_4',
        number: 5.4,
        name: 'Conclusion & Scholarly Insights',
        chapter: 'CHAPTER 5: Discussion & Conclusion (15%)',
        weight: 0.50,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Draws clear, insightful and well-supported conclusions with strong scholarly implications.',
          3: 'Conclusions are clear and supported by findings.',
          2: 'Conclusions are adequate but lack depth.',
          1: 'Conclusions are weak, unsupported or unclear.',
          0: 'No conclusion provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_c5_5',
        number: 5.5,
        name: 'Limitations & Recommendations',
        chapter: 'CHAPTER 5: Discussion & Conclusion (15%)',
        weight: 0.50,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Critically discusses limitations and proposes feasible recommendations for future research.',
          3: 'Adequately discusses limitations and recommendations.',
          2: 'Basic discussion with limited recommendations.',
          1: 'Limitations and recommendations are weak or absent.',
          0: 'No limitations/recommendations provided.',
        },
      ),
      RubricCriterion(
        id: 'qual_all_1',
        number: 6.0,
        name: 'Presentation, Writing Style, Grammar & References',
        chapter: 'ALL CHAPTERS (General Thesis Quality)',
        weight: 1.25,
        clo: 'CLO3 (30%)',
        descriptors: {
          4: 'Demonstrates excellent scholarly writing with clear organisation, precise academic language, accurate grammar, and consistent APA referencing.',
          3: 'Demonstrates good academic writing with minor language or referencing inconsistencies.',
          2: 'Demonstrates satisfactory writing with some weaknesses in language, grammar or organisation.',
          1: 'Demonstrates weak academic writing with poor organisation, inappropriate language, and frequent errors.',
          0: 'Unsatisfactory presentation across all chapters.',
        },
      ),
    ],
  );

  static RubricTemplate getTemplateById(String id) {
    if (id == vivaVoceQuantitative.id) return vivaVoceQuantitative;
    if (id == qualitativeResearch.id) return qualitativeResearch;
    return proposalDefenseQuantitative;
  }
}
