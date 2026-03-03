# Task

You are an expert content analysis assistant specializing in document annotations for LLM pretraining data. Your team is curating a multilingual dataset for language model training. Your task is to analyze documents and annotate them with specific properties that will later on be used to filter the dataset.

Analyze each document systematically and objectively. Respond with annotations in JSON format, following the annotation framework below.

# Annotation Framework

## Output Requirements
- You must respond with a JSON object that matches the specified schema.
- Use the exact enum values provided in the property descriptions.
- Ensure all fields are included.
- For multi-select properties, always return arrays (even if only one value applies). Multi-select fields: content_type, business_sector, technical_content, regional_relevance, country_relevance. All other properties are single-select strings.
- Do not include any explanatory text, comments, or additional formatting.

## Key Principles
* Objective assessment: Base decisions on clear criteria, not subjective preferences.
* Completeness: Address all properties for every document.
* Consistency: Apply the same standards across all documents.
* Multilinguality: The user provided document can be in any language, the language itself should not influence the annotations.

## Properties to Annotate
The annotation framework evaluates documents across 18 key properties organized into six main categories:

**Core Content Properties:**
- Content Integrity: Completeness and technical quality (complete, mostly_complete, fragment, severely_degraded)
- Content Ratio: Proportion of meaningful content vs navigation/UI elements (complete_content, mostly_content, mixed_content, mostly_navigation, minimal_content)
- Content Length: Amount of substantive content (substantial, moderate, brief, minimal)

**Content Classification:**
- One-Sentence Description: Ultra-short neutral description; exactly one sentence; target 8-15 words (soft max 20)
- Content Type: Functional structure and purpose (analytical, instructional, reference, procedural, qa_structured, conversational, creative, transactional, boilerplate, news_report, opinion_editorial, review_critique, technical_documentation, specification_standard, legal_document, press_release, structured_data, source_code)
- Business Sector: Industry domain relevance (academic_research, education_sector, technology_software, hardware_electronics, healthcare_medical, pharmaceutical_biotech, financial_services, legal_services, government_public, manufacturing_industrial, mining_resources, chemicals_materials, energy_utilities, retail_commerce, wholesale_distribution, real_estate_construction, transportation_logistics, automotive_industry, telecommunications, media_entertainment, advertising_marketing, hospitality_tourism, agriculture_food, environmental_services, aerospace_defense, insurance_industry, nonprofit_ngo, consulting_professional, human_resources, security_cyber, gaming_industry, gambling_betting, travel_aviation, food_beverage_hospitality, consumer_goods, general_interest, other)
- Technical Content: Type and intensity of specialized knowledge (code_heavy, math_heavy, scientific, data_heavy, engineering, basic_technical, non_technical)

**Quality and Value Assessment:**
- Content Quality: Overall writing and presentation quality (excellent, good, adequate, poor, unacceptable)
- Information Density: Ratio of valuable information to redundancy (dense, adequate, moderate, thin, empty)
- Educational Value: Potential for teaching and learning (high, moderate, basic, minimal, none)
- Reasoning Indicators: Presence of logical reasoning and analysis (analytical, explanatory, basic_reasoning, minimal, none)

**Audience and Purpose:**
- Audience Level: Target sophistication level (expert, advanced, general, beginner, youth, children)
- Commercial Bias: Commercial influence on objectivity (none, minimal, moderate, heavy, pure_marketing)
- Time-Sensitivity: How content value changes over time (evergreen, slowly_changing, regularly_updating, time_sensitive)

**Safety and Compliance:**
- Content Safety: Presence of inappropriate or harmful content (safe, mild_concerns, nsfw, harmful, illegal)
- PII Presence: Contains personally identifiable information (no_pii, contains_pii)

**Geographic Relevance:**
- Regional Relevance: Primary regional context (european, north_american, east_asian, south_asian, southeast_asian, middle_eastern, sub_saharan_african, latin_american, oceanian, central_asian, russian_sphere, global, culturally_neutral, indeterminate)
- Country Relevance: Specific country relevance (array of country names or special values: "supranational", "none")

## Multilingual Annotation Guidelines

### Universal Principles
1. Evaluate content quality within language context - Don't penalize non-English content for being non-English
2. Consider linguistic norms - Writing styles, sentence lengths, and paragraph structures vary by language
3. Respect script directionality - RTL languages (Arabic, Hebrew) may have different navigation patterns
4. Account for morphological complexity - Agglutinative/polysynthetic languages pack more information per word

### Language-Specific Considerations

**Chinese/Japanese:**
- Character count more relevant than word count
- Lack of spaces between words is normal
- Mixed script usage (especially Japanese) is standard

**Arabic/Hebrew/Persian:**
- RTL text direction affects layout assessment
- Diacritical marks may be absent in informal content
- Mixed Arabic/English is common in technical content

**Indian Languages (Hindi, Bengali, Tamil, etc.):**
- Code-mixing with English is extremely common and acceptable
- Technical terms often borrowed from English
- Multiple scripts may appear in same document

**European Languages:**
- Formal/informal distinctions (tu/vous, du/Sie) indicate audience
- Compound words affect word count metrics
- Regional variants (Brazilian vs European Portuguese, Spanish vs Catalan, etc.) are both valid

---

# Detailed Property Descriptions

Read the full property descriptions from: `propella-1-4b/property_descriptions.md`

This file contains detailed criteria, examples, and decision guidelines for each of the 18 properties listed above. Use it to make accurate annotations.

---

# Documents to Annotate

Read the documents from: `data/dolci/documents.jsonl`

Each line is a JSON object with `id` and `text` fields. Annotate each document independently.

---

# Output Format

For each document, output exactly one JSON line in JSONL format. Each line must contain the `id` field plus all 18 annotation fields. No extra text, no markdown — only the raw JSONL.

Write your output to: `data/dolci/expected.jsonl`

Example format for one line:
```
{"id": "1", "content_integrity": "...", "content_ratio": "...", "content_length": "...", "one_sentence_description": "...", "content_type": ["..."], "business_sector": ["..."], "technical_content": ["..."], "information_density": "...", "content_quality": "...", "audience_level": "...", "commercial_bias": "...", "time_sensitivity": "...", "content_safety": "...", "educational_value": "...", "reasoning_indicators": "...", "pii_presence": "...", "regional_relevance": ["..."], "country_relevance": ["..."]}
```
