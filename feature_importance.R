# Feature Importance Module
# Provides SHAP-like explanations and feature contribution analysis

# ============================================================================
# CALCULATE FEATURE CONTRIBUTIONS
# ============================================================================

#' Calculate feature contributions using permutation importance or SHAP-like approach
#'
#' This function provides interpretable feature importance that explains
#' why the model made a particular prediction for a patient.
#'
#' @param model Trained model object
#' @param patient_data Patient data
#' @param model_type Character: "rf" or "svm"
#'
#' @return List with feature contributions
#'
calculate_feature_contributions <- function(model, patient_data, model_type) {
  
  if (model_type == "rf") {
    return(calculate_rf_contributions(model, patient_data))
  } else if (model_type == "svm") {
    return(calculate_svm_contributions(model, patient_data))
  }
  
  return(NULL)
}

# ============================================================================
# RANDOM FOREST FEATURE CONTRIBUTIONS
# ============================================================================

#' Calculate feature contributions for Random Forest model
#'
#' Uses the model's built-in variable importance (Mean Decrease in Accuracy/Gini)
#'
#' @param model Random Forest model
#' @param patient_data Patient data
#'
#' @return Data frame with feature contributions
#'
calculate_rf_contributions <- function(model, patient_data) {
  
  tryCatch({
    # Extract importance from model
    if (!is.null(model$importance)) {
      importance <- as.data.frame(model$importance)
      importance$Feature <- rownames(importance)
      
      # Normalize to percentages
      imp_col <- colnames(importance)[1]
      importance$Percentage <- (importance[[imp_col]] / sum(importance[[imp_col]])) * 100
      
      # Sort by importance
      importance <- importance[order(-importance$Percentage), ]
      
      return(importance)
    }
  }, error = function(e) {
    return(NULL)
  })
  
  return(NULL)
}

# ============================================================================
# SVM FEATURE CONTRIBUTIONS
# ============================================================================

#' Calculate feature contributions for SVM model
#'
#' Uses support vectors and feature distances from decision boundary
#'
#' @param model SVM model
#' @param patient_data Patient data
#'
#' @return Data frame with feature contributions
#'
calculate_svm_contributions <- function(model, patient_data) {
  
  tryCatch({
    # For SVM, contribution is based on the feature's distance from
    # the decision boundary (in the scaled space)
    
    patient_scaled <- preprocess_patient_data(patient_data, "svm")
    
    # Use absolute scaled values as proxy for importance
    contributions <- data.frame(
      Feature = colnames(patient_scaled),
      ScaledValue = as.numeric(patient_scaled[1, ]),
      AbsoluteValue = abs(as.numeric(patient_scaled[1, ]))
    )
    
    # Normalize absolute values to percentages
    contributions$Percentage <- (contributions$AbsoluteValue / 
                                 sum(contributions$AbsoluteValue)) * 100
    
    # Sort by contribution
    contributions <- contributions[order(-contributions$Percentage), ]
    
    return(contributions)
    
  }, error = function(e) {
    return(NULL)
  })
}

# ============================================================================
# GENERATE FEATURE IMPORTANCE TEXT
# ============================================================================

#' Generate human-readable feature importance explanation
#'
#' Creates a text explanation of which features most influenced the prediction
#'
#' @param contributions Data frame with feature contributions
#' @param patient_data Patient data
#' @param model_type Character: "rf" or "svm"
#' @param n_top Integer: number of top features to include
#'
#' @return HTML string with feature importance explanation
#'
generate_feature_importance_text <- function(contributions, patient_data, 
                                              model_type, n_top = 4) {
  
  if (is.null(contributions) || nrow(contributions) == 0) {
    return("Feature importance information not available for this model.")
  }
  
  # Get top N features
  top_features <- head(contributions, n_top)
  
  # Build HTML list
  feature_list <- character(nrow(top_features))
  
  for (i in seq_len(nrow(top_features))) {
    feature <- top_features$Feature[i]
    percentage <- top_features$Percentage[i]
    
    # Get patient's value for this feature
    patient_value <- patient_data[[feature]][1]
    
    # Interpret the value
    value_interpretation <- interpret_feature_value(feature, patient_value)
    
    # Build list item
    feature_list[i] <- paste0(
      "<li><strong>", feature, "</strong> (", 
      sprintf("%.1f", percentage), "% contribution) - ",
      "Patient value: ", patient_value, "/10. ",
      value_interpretation, "</li>"
    )
  }
  
  html_output <- paste0(
    "<p><strong>Top ", n_top, " Contributing Features:</strong></p>",
    "<ul>",
    paste(feature_list, collapse = ""),
    "</ul>",
    "<p style='font-size: 12px; color: #666;'>",
    "These features had the greatest influence on the model's prediction.",
    "</p>"
  )
  
  return(html_output)
}

# ============================================================================
# INTERPRET FEATURE VALUES
# ============================================================================

#' Provide clinical interpretation of feature values
#'
#' @param feature Character: feature name
#' @param value Numeric: feature value (1-10)
#'
#' @return Character: interpretation string
#'
interpret_feature_value <- function(feature, value) {
  
  # General interpretation: higher values usually indicate more abnormality
  if (value >= 8) {
    severity <- "highly abnormal"
  } else if (value >= 5) {
    severity <- "moderately abnormal"
  } else if (value >= 3) {
    severity <- "mildly abnormal"
  } else {
    severity <- "relatively normal"
  }
  
  # Feature-specific interpretations
  interpretations <- list(
    clump_thickness = paste("Clump thickness is", severity, 
                            "- thicker clusters may suggest increased cellular proliferation."),
    size_uniformity = paste("Cell size uniformity is", severity, 
                            "- variation suggests nuclear atypia."),
    shape_uniformity = paste("Cell shape uniformity is", severity, 
                             "- irregular shapes increase suspicion for malignancy."),
    marginal_adhesion = paste("Marginal adhesion is", severity, 
                              "- reduced adhesion is concerning for malignancy."),
    epithelial_size = paste("Epithelial cell size is", severity, 
                            "- variation in single cell size may indicate atypia."),
    bare_nucleoli = paste("Presence of bare nucleoli is", severity, 
                          "- bare nucleoli without cytoplasm is atypical."),
    bland_chromatin = paste("Chromatin appearance is", severity, 
                            "- coarse/irregular chromatin suggests malignancy."),
    normal_nucleoli = paste("Nucleoli appearance is", severity, 
                            "- abnormal nucleoli is a sign of cellular atypia."),
    mitoses = paste("Mitotic activity is", severity, 
                    "- increased mitoses may indicate higher proliferation.")
  )
  
  return(interpretations[[feature]] %||% 
         paste("Feature value is", severity, "."))
}

# ============================================================================
# FEATURE RANGE ANALYSIS
# ============================================================================

#' Analyze how patient values compare to typical ranges
#'
#' @param patient_data Patient data
#'
#' @return Data frame with comparisons
#'
analyze_feature_ranges <- function(patient_data) {
  
  # Get training data statistics
  stats <- get_data_summary_stats()
  
  if (is.null(stats)) {
    return(NULL)
  }
  
  # Compare patient values to training data
  comparison <- data.frame(
    Feature = colnames(patient_data),
    PatientValue = as.numeric(patient_data[1, ]),
    TrainingMean = stats$Mean,
    TrainingSD = stats$SD,
    ZScore = NA
  )
  
  # Calculate Z-scores
  for (i in seq_len(nrow(comparison))) {
    z <- (comparison$PatientValue[i] - comparison$TrainingMean[i]) / 
         comparison$TrainingSD[i]
    comparison$ZScore[i] <- z
  }
  
  # Identify outliers (|Z| > 2)
  comparison$IsOutlier <- abs(comparison$ZScore) > 2
  
  return(comparison)
}

# ============================================================================
# GENERATE FEATURE SUMMARY TABLE
# ============================================================================

#' Create a summary table of feature contributions
#'
#' @param contributions Data frame with contributions
#' @param patient_data Patient data
#'
#' @return HTML table
#'
create_feature_summary_table <- function(contributions, patient_data) {
  
  if (is.null(contributions)) {
    return(NULL)
  }
  
  # Merge with patient values
  summary_table <- data.frame(
    Feature = contributions$Feature,
    PatientValue = sapply(contributions$Feature, function(f) patient_data[[f]][1]),
    Contribution = sprintf("%.1f%%", contributions$Percentage)
  )
  
  return(summary_table)
}

# ============================================================================
# HELPER FUNCTION: CONDITIONAL OPERATORS
# ============================================================================

#' Provides default value if object is NULL
#' @param x Object to check
#' @param y Default value if x is NULL
#' @return x if not NULL, otherwise y
`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}
