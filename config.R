# Configuration file for Breast Cancer Screener
# Defines feature specifications, model paths, and data preprocessing parameters

# ============================================================================
# FEATURE DEFINITIONS
# ============================================================================

FEATURE_SPECS <- list(
  clump_thickness = list(
    label = "Clump Thickness",
    description = "Thickness of cell clusters",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  size_uniformity = list(
    label = "Size Uniformity",
    description = "Uniformity of nuclear size",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  shape_uniformity = list(
    label = "Shape Uniformity",
    description = "Uniformity of nuclear shape",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  marginal_adhesion = list(
    label = "Marginal Adhesion",
    description = "Degree of adhesion between cell clusters",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  epithelial_size = list(
    label = "Single Epithelial Cell Size",
    description = "Size variation of individual epithelial cells",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  bare_nucleoli = list(
    label = "Bare Nucleoli",
    description = "Presence of nucleoli without surrounding cytoplasm",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  bland_chromatin = list(
    label = "Bland Chromatin",
    description = "Nature of nuclear chromatin (bland vs coarse)",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  normal_nucleoli = list(
    label = "Normal Nucleoli",
    description = "Presence and characteristics of nucleoli",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  ),
  mitoses = list(
    label = "Mitoses",
    description = "Number and abnormality of mitotic figures",
    min = 1,
    max = 10,
    scale_type = "ordinal"
  )
)

# ============================================================================
# MODEL PATHS AND SETTINGS
# ============================================================================

MODEL_PATHS <- list(
  rf_oob = "models/rf_oob_model.rds",
  svm_rbf = "models/svm_model.rds"
)

# Data preprocessing configuration
DATA_CONFIG <- list(
  # Path to original training data (used for reference on preprocessing)
  training_data_path = "data/bcDataClean.csv",
  
  # SVM scaling parameters (computed from training data)
  # These are used to scale new patient data for SVM predictions
  scaling_params = list(
    means = NULL,      # Will be loaded from data or models
    sds = NULL         # Will be loaded from data or models
  ),
  
  # Factor levels for categorical variables (if any)
  factor_levels = list(
    # Define any factor levels needed for model consistency
  ),
  
  # Features in the order expected by models
  feature_order = c(
    "clump_thickness",
    "size_uniformity",
    "shape_uniformity",
    "marginal_adhesion",
    "epithelial_size",
    "bare_nucleoli",
    "bland_chromatin",
    "normal_nucleoli",
    "mitoses"
  )
)

# ============================================================================
# INTERPRETATION THRESHOLDS
# ============================================================================

INTERPRETATION_RULES <- list(
  # Probability thresholds for clinical interpretation
  high_risk_threshold = 0.7,    # > 0.7: Very high probability of malignancy
  medium_risk_threshold = 0.5,  # 0.5-0.7: High probability of malignancy
  low_risk_threshold = 0.3      # < 0.3: Low probability of malignancy
)

# ============================================================================
# CLINICAL RECOMMENDATIONS
# ============================================================================

CLINICAL_MESSAGES <- list(
  benign_low = list(
    title = "Low Probability of Malignancy",
    message = "Findings are consistent with benign cytology.",
    recommendations = c(
      "Routine follow-up with standard screening intervals",
      "Correlate with clinical examination and imaging findings",
      "Consider repeat cytology if clinically indicated",
      "Document findings in patient medical record"
    )
  ),
  
  benign_medium = list(
    title = "Intermediate Probability",
    message = "Results show features suggestive of benign disease, but clinical correlation is important.",
    recommendations = c(
      "Recommend clinical examination and imaging correlation",
      "Consider closer follow-up at 3-6 months if any clinical suspicion",
      "May warrant repeat cytology or imaging if imaging findings are inconclusive"
    )
  ),
  
  malignant_medium = list(
    title = "Elevated Probability of Malignancy",
    message = "Findings suggest possible malignancy and warrant further evaluation.",
    recommendations = c(
      "Recommend prompt referral for clinical evaluation",
      "Imaging correlation essential (mammography/ultrasound if not recent)",
      "Consider biopsy if not already performed",
      "Triple assessment recommended (clinical, imaging, cytology/biopsy)"
    )
  ),
  
  malignant_high = list(
    title = "High Probability of Malignancy",
    message = "Findings are highly suggestive of malignancy.",
    recommendations = c(
      "URGENT: Recommend immediate referral for triple assessment",
      "Imaging should be performed/updated (mammography, ultrasound, or MRI as appropriate)",
      "Biopsy is strongly recommended for tissue diagnosis",
      "Multidisciplinary team discussion advised",
      "Patient communication and counseling regarding next steps"
    )
  )
)

# ============================================================================
# SHINY UI CONFIGURATION
# ============================================================================

UI_CONFIG <- list(
  # Colors for result visualization
  benign_color = "#28a745",      # Green
  malignant_color = "#dc3545",   # Red
  
  # Font configurations
  title_font_size = "24px",
  result_font_size = "20px",
  
  # Layout configuration
  input_column_width = 4,
  output_column_width = 8
)
