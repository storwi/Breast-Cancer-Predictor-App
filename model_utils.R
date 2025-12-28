# Model Utilities Module
# Handles loading pre-trained models and generating predictions with interpretations

library(randomForest)

# ============================================================================
# MODEL LOADING AND CACHING
# ============================================================================

# Global environment to cache loaded models (loaded once at app startup)
.model_cache <- new.env()

#' Load pre-trained model from disk
#'
#' Loads the model only once and caches it in memory for efficiency.
#' Subsequent calls return the cached model.
#'
#' @param model_type Character: "rf" for Random Forest or "svm" for SVM
#'
#' @return The loaded model object
#'
load_model <- function(model_type) {
  
  cache_key <- paste0("model_", model_type)
  
  # Check if model is already cached
  if (exists(cache_key, envir = .model_cache)) {
    return(get(cache_key, envir = .model_cache))
  }
  
  # Determine model path
  if (model_type == "rf") {
    model_path <- MODEL_PATHS$rf_oob
  } else if (model_type == "svm") {
    model_path <- MODEL_PATHS$svm_rbf
  } else {
    stop("Unknown model type: ", model_type)
  }
  
  # Check if model file exists
  if (!file.exists(model_path)) {
    stop("Model file not found: ", model_path)
  }
  
  # Load model
  model <- readRDS(model_path)
  
  # Cache the model
  assign(cache_key, model, envir = .model_cache)
  
  return(model)
}

# ============================================================================
# GENERATE PREDICTIONS
# ============================================================================

#' Generate prediction from selected model
#'
#' Preprocesses patient data, loads the selected model, and generates
#' a prediction with probability estimates.
#'
#' @param patient_data Data frame with patient input values
#' @param model_type Character: "rf" for Random Forest or "svm" for SVM
#'
#' @return List with prediction results
#'
get_prediction <- function(patient_data, model_type = "rf") {
  
  # Validate input
  validation <- validate_input_data(patient_data)
  if (!validation$valid) {
    return(list(
      error = TRUE,
      message = paste("Input validation failed:", 
                      paste(validation$warnings, collapse = "; "))
    ))
  }
  
  # Preprocess data
  patient_processed <- preprocess_patient_data(patient_data, model_type)
  
  # Load model
  tryCatch({
    model <- load_model(model_type)
  }, error = function(e) {
    return(list(
      error = TRUE,
      message = paste("Error loading model:", e$message)
    ))
  })
  
  # Generate prediction
  if (model_type == "rf") {
    prediction_result <- predict_random_forest(model, patient_processed)
  } else if (model_type == "svm") {
    prediction_result <- predict_svm(model, patient_processed)
  }
  
  # Add top features
  prediction_result$top_features <- get_top_contributing_features(
    model, 
    patient_data, 
    model_type
  )
  
  return(prediction_result)
}

# ============================================================================
# RANDOM FOREST PREDICTION
# ============================================================================

#' Predict using Random Forest model (OOB)
#'
#' @param model Trained Random Forest model
#' @param patient_data Preprocessed patient data
#'
#' @return List with class prediction and probability
#'
predict_random_forest <- function(model, patient_data) {
  
  # Predict class
  class_pred <- predict(model, patient_data, type = "class")
  
  # Predict probabilities
  prob_pred <- predict(model, patient_data, type = "prob")
  
  # Extract probability of malignancy (usually the "Malignant" class)
  if (is.matrix(prob_pred)) {
    # Multiple predictions
    prob_malignant <- prob_pred[, "Malignant"]
  } else {
    # Single prediction
    prob_malignant <- prob_pred["Malignant"]
  }
  
  # Handle case where class names might be different
  predicted_class <- as.character(class_pred[1])
  
  return(list(
    predicted_class = predicted_class,
    probability = as.numeric(prob_malignant),
    model_type = "rf",
    confidence = "moderate"
  ))
}

# ============================================================================
# SVM PREDICTION
# ============================================================================

#' Predict using SVM model (RBF kernel)
#'
#' @param model Trained SVM model
#' @param patient_data Preprocessed and scaled patient data
#'
#' @return List with class prediction and probability
#'
predict_svm <- function(model, patient_data) {
  
  # Check if e1071 is available
  if (!requireNamespace("e1071", quietly = TRUE)) {
    stop("e1071 package required for SVM predictions. Install with: install.packages('e1071')")
  }
  
  # Predict class
  class_pred <- e1071::predict(model, patient_data)
  
  # Predict decision values (can be converted to probability)
  decision_values <- e1071::predict(model, patient_data, decision.values = TRUE)
  
  # Convert decision values to probability (sigmoid function)
  # This is a heuristic; ideally use calibrated probabilities from training
  decision_val <- attr(decision_values, "decision.values")[1, 1]
  
  # Sigmoid-like transformation to get probability
  prob_malignant <- 1 / (1 + exp(-decision_val))
  
  # Ensure probability is in [0, 1]
  prob_malignant <- pmax(0, pmin(1, prob_malignant))
  
  predicted_class <- as.character(class_pred[1])
  
  return(list(
    predicted_class = predicted_class,
    probability = prob_malignant,
    model_type = "svm",
    confidence = "moderate"
  ))
}

# ============================================================================
# FEATURE IMPORTANCE
# ============================================================================

#' Get top contributing features for the prediction
#'
#' For Random Forest: uses variable importance (mean decrease in accuracy/gini)
#' For SVM: uses absolute feature values as proxy for importance
#'
#' @param model Trained model object
#' @param patient_data Original (unscaled) patient data
#' @param model_type Character: "rf" or "svm"
#'
#' @return Character vector with top feature descriptions
#'
get_top_contributing_features <- function(model, patient_data, model_type) {
  
  if (model_type == "rf") {
    return(get_rf_top_features(model, patient_data))
  } else if (model_type == "svm") {
    return(get_svm_top_features(model, patient_data))
  }
  
  return("Feature importance not available")
}

#' Get top features from Random Forest model
#'
#' Uses variable importance from the model
#'
#' @param model Random Forest model object
#' @param patient_data Patient data (for reference)
#'
#' @return Character vector with top feature descriptions
#'
get_rf_top_features <- function(model, patient_data) {
  
  tryCatch({
    # Get variable importance
    importance_df <- as.data.frame(model$importance)
    importance_df$Feature <- rownames(importance_df)
    
    # Sort by importance (first column is usually MeanDecreaseAccuracy)
    importance_df <- importance_df[order(-importance_df[[1]]), ]
    
    # Get top 3-4 features
    n_top <- min(4, nrow(importance_df))
    top_features <- importance_df$Feature[1:n_top]
    
    # Create descriptive text
    feature_labels <- DATA_CONFIG$feature_order
    descriptions <- c()
    
    for (i in seq_along(top_features)) {
      feature <- top_features[i]
      importance_score <- importance_df[[1]][i]
      patient_value <- patient_data[[feature]][1]
      
      # Create description
      desc <- paste0(
        i, ". <strong>", feature, "</strong> (value: ", 
        patient_value, "/10) - ",
        sprintf("Importance: %.2f", importance_score)
      )
      descriptions <- c(descriptions, desc)
    }
    
    return(descriptions)
    
  }, error = function(e) {
    return("Unable to extract feature importance from model")
  })
}

#' Get top features from SVM model based on feature values
#'
#' For SVM, uses absolute feature values as proxy for contribution
#' (higher absolute values generally have more influence on decision boundary)
#'
#' @param model SVM model object
#' @param patient_data Patient data
#'
#' @return Character vector with top feature descriptions
#'
get_svm_top_features <- function(model, patient_data) {
  
  tryCatch({
    # Use absolute patient values as proxy for importance
    # (in scaled space, larger absolute values are farther from decision boundary)
    feature_importance <- abs(as.numeric(patient_data[1, ]))
    
    # Create data frame
    importance_df <- data.frame(
      Feature = colnames(patient_data),
      Importance = feature_importance,
      Value = as.numeric(patient_data[1, ])
    )
    
    # Sort by importance
    importance_df <- importance_df[order(-importance_df$Importance), ]
    
    # Get top 3-4 features
    n_top <- min(4, nrow(importance_df))
    
    descriptions <- c()
    for (i in 1:n_top) {
      feature <- importance_df$Feature[i]
      value <- importance_df$Value[i]
      
      desc <- paste0(
        i, ". <strong>", feature, "</strong> (value: ", 
        value, "/10)"
      )
      descriptions <- c(descriptions, desc)
    }
    
    return(descriptions)
    
  }, error = function(e) {
    return("Unable to extract feature importance from model")
  })
}

# ============================================================================
# PREDICTION SUMMARY
# ============================================================================

#' Format prediction results for display
#'
#' @param prediction_result List with prediction results
#'
#' @return Formatted string for display
#'
format_prediction_summary <- function(prediction_result) {
  
  if (!is.null(prediction_result$error)) {
    return(paste("<p style='color: red;'><strong>Error:</strong>", 
                 prediction_result$message, "</p>"))
  }
  
  prob_pct <- sprintf("%.1f", prediction_result$probability * 100)
  
  summary <- paste0(
    "<p><strong>Predicted Class:</strong> ", prediction_result$predicted_class, "</p>",
    "<p><strong>Probability of Malignancy:</strong> ", prob_pct, "%</p>",
    "<p><strong>Model:</strong> ", 
    ifelse(prediction_result$model_type == "rf", 
           "Random Forest (OOB)", 
           "SVM (RBF Kernel)"),
    "</p>"
  )
  
  return(summary)
}
