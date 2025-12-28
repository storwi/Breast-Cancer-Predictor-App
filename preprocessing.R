# Data Preprocessing Module
# Handles encoding, scaling, and feature engineering to match the training pipeline

library(tidyverse)

# ============================================================================
# PREPROCESS PATIENT DATA
# ============================================================================

#' Preprocess patient input data for model prediction
#'
#' This function ensures that patient input data is processed in exactly the same way
#' as the training data, including feature ordering, scaling (for SVM), and encoding.
#'
#' @param patient_data A data frame with patient input values
#' @param model_type Character string: "rf" for Random Forest or "svm" for SVM
#'
#' @return A data frame with preprocessed features ready for prediction
#'
preprocess_patient_data <- function(patient_data, model_type = "rf") {
  
  # Ensure feature order matches training data
  feature_order <- DATA_CONFIG$feature_order
  
  # Reorder data to match expected feature order
  patient_processed <- patient_data[, feature_order]
  
  # For SVM, scale the data using training data parameters
  if (model_type == "svm") {
    patient_processed <- scale_for_svm(patient_processed)
  }
  
  return(patient_processed)
}

# ============================================================================
# SVM SCALING FUNCTION
# ============================================================================

#' Scale patient data using training data statistics
#'
#' Applies standardization (z-score normalization) to patient data
#' using the mean and standard deviation from the training data.
#'
#' @param patient_data A data frame with patient values
#'
#' @return Scaled data frame
#'
scale_for_svm <- function(patient_data) {
  
  # Load or initialize scaling parameters
  scaling_params <- load_scaling_parameters()
  
  # Apply scaling: (x - mean) / sd
  scaled_data <- patient_data
  
  for (feature in colnames(patient_data)) {
    if (!is.null(scaling_params$means) && !is.null(scaling_params$sds)) {
      mean_val <- scaling_params$means[[feature]]
      sd_val <- scaling_params$sds[[feature]]
      
      if (!is.na(mean_val) && !is.na(sd_val) && sd_val > 0) {
        scaled_data[[feature]] <- (patient_data[[feature]] - mean_val) / sd_val
      }
    }
  }
  
  return(scaled_data)
}

# ============================================================================
# LOAD SCALING PARAMETERS
# ============================================================================

#' Load or compute scaling parameters from training data
#'
#' These parameters are used to ensure consistent scaling across SVM predictions.
#' In production, these would be saved from the model training process.
#'
#' @return A list with 'means' and 'sds' for each feature
#'
load_scaling_parameters <- function() {
  
  # Try to load from cached parameters (if available)
  if (file.exists("data/scaling_params.rds")) {
    return(readRDS("data/scaling_params.rds"))
  }
  
  # Otherwise, compute from training data
  if (file.exists(DATA_CONFIG$training_data_path)) {
    training_data <- read.csv(DATA_CONFIG$training_data_path)
    
    # Select only numeric features (the 9 predictors)
    feature_cols <- DATA_CONFIG$feature_order
    numeric_data <- training_data[, feature_cols]
    
    # Compute means and standard deviations
    scaling_params <- list(
      means = sapply(numeric_data, mean, na.rm = TRUE),
      sds = sapply(numeric_data, sd, na.rm = TRUE)
    )
    
    return(scaling_params)
  }
  
  # Fallback: return empty list (no scaling applied)
  return(list(means = NULL, sds = NULL))
}

# ============================================================================
# VALIDATE INPUT DATA
# ============================================================================

#' Validate patient input values are within expected ranges
#'
#' Checks that all input values fall within the 1-10 ordinal scale
#' and provides warnings if values are unusual.
#'
#' @param patient_data A data frame with patient input values
#'
#' @return List with validation results and any warnings
#'
validate_input_data <- function(patient_data) {
  
  warnings <- character()
  valid <- TRUE
  
  # Check each feature is within expected range
  for (feature in colnames(patient_data)) {
    value <- patient_data[[feature]]
    
    if (is.na(value)) {
      warnings <- c(warnings, paste("Missing value for", feature))
      valid <- FALSE
    } else if (value < 1 || value > 10) {
      warnings <- c(warnings, paste(feature, "value out of range (1-10)"))
      valid <- FALSE
    }
  }
  
  return(list(
    valid = valid,
    warnings = warnings
  ))
}

# ============================================================================
# ENCODE CATEGORICAL FEATURES (if needed)
# ============================================================================

#' Apply any categorical encoding needed for model compatibility
#'
#' If the training pipeline included categorical encoding (e.g., one-hot encoding),
#' this function applies the same transformation.
#'
#' @param patient_data A data frame with patient data
#'
#' @return Encoded data frame
#'
encode_categorical_features <- function(patient_data) {
  
  # In this breast cancer dataset, all features are ordinal/numeric (1-10)
  # so no additional categorical encoding is needed.
  # This function serves as a template for datasets with categorical variables.
  
  return(patient_data)
}

# ============================================================================
# LOAD AND PREPARE TRAINING DATA
# ============================================================================

#' Load the training dataset (for reference/validation)
#'
#' @return Training data frame
#'
load_training_data <- function() {
  
  if (!file.exists(DATA_CONFIG$training_data_path)) {
    warning("Training data file not found at: ", DATA_CONFIG$training_data_path)
    return(NULL)
  }
  
  training_data <- read.csv(
    DATA_CONFIG$training_data_path,
    stringsAsFactors = FALSE
  )
  
  return(training_data)
}

# ============================================================================
# GET DATA SUMMARY STATISTICS
# ============================================================================

#' Get summary statistics from training data for reference
#'
#' Useful for understanding the distribution of features and validating
#' that patient input values are reasonable.
#'
#' @return Data frame with feature statistics
#'
get_data_summary_stats <- function() {
  
  training_data <- load_training_data()
  
  if (is.null(training_data)) {
    return(NULL)
  }
  
  feature_order <- DATA_CONFIG$feature_order
  numeric_data <- training_data[, feature_order]
  
  stats <- data.frame(
    Feature = feature_order,
    Min = sapply(numeric_data, min, na.rm = TRUE),
    Mean = sapply(numeric_data, mean, na.rm = TRUE),
    Median = sapply(numeric_data, median, na.rm = TRUE),
    Max = sapply(numeric_data, max, na.rm = TRUE),
    SD = sapply(numeric_data, sd, na.rm = TRUE)
  )
  
  return(stats)
}
