# Setup Script: Generate Test Models and Sample Data
# This script creates dummy pre-trained models and sample training data for testing
# Run this ONCE before running the Shiny app

library(randomForest)
library(e1071)
library(tidyverse)

# ============================================================================
# CREATE SAMPLE TRAINING DATA
# ============================================================================

# Generate synthetic breast cancer dataset (similar to UCI Breast Cancer dataset)
set.seed(42)

n_samples <- 200

# Generate features with different distributions for benign vs malignant
synthetic_data <- data.frame(
  clump_thickness = c(
    rnorm(n_samples/2, mean = 3, sd = 1.5),      # Benign
    rnorm(n_samples/2, mean = 7, sd = 1.5)       # Malignant
  ),
  size_uniformity = c(
    rnorm(n_samples/2, mean = 2, sd = 1.2),
    rnorm(n_samples/2, mean = 6.5, sd = 1.5)
  ),
  shape_uniformity = c(
    rnorm(n_samples/2, mean = 2, sd = 1.2),
    rnorm(n_samples/2, mean = 6, sd = 1.5)
  ),
  marginal_adhesion = c(
    rnorm(n_samples/2, mean = 2.5, sd = 1.3),
    rnorm(n_samples/2, mean = 6.5, sd = 1.5)
  ),
  epithelial_size = c(
    rnorm(n_samples/2, mean = 2, sd = 1.2),
    rnorm(n_samples/2, mean = 6, sd = 1.5)
  ),
  bare_nucleoli = c(
    rnorm(n_samples/2, mean = 1.5, sd = 1),
    rnorm(n_samples/2, mean = 7, sd = 1.5)
  ),
  bland_chromatin = c(
    rnorm(n_samples/2, mean = 3, sd = 1.3),
    rnorm(n_samples/2, mean = 7, sd = 1.2)
  ),
  normal_nucleoli = c(
    rnorm(n_samples/2, mean = 2, sd = 1.2),
    rnorm(n_samples/2, mean = 6.5, sd = 1.5)
  ),
  mitoses = c(
    rnorm(n_samples/2, mean = 1.5, sd = 1),
    rnorm(n_samples/2, mean = 6, sd = 1.5)
  ),
  diagnosis = c(
    rep("Benign", n_samples/2),
    rep("Malignant", n_samples/2)
  )
)

# Clip values to 1-10 range
numeric_cols <- colnames(synthetic_data)[1:9]
for (col in numeric_cols) {
  synthetic_data[[col]] <- pmax(1, pmin(10, round(synthetic_data[[col]])))
}

# Convert diagnosis to factor
synthetic_data$diagnosis <- factor(synthetic_data$diagnosis, 
                                   levels = c("Benign", "Malignant"))

# Display summary
cat("=== Generated Synthetic Training Data ===\n")
print(head(synthetic_data))
cat("\nData Summary:\n")
print(summary(synthetic_data))

# Save the clean data
dir.create("data", showWarnings = FALSE)
write.csv(synthetic_data, "data/bcDataClean.csv", row.names = FALSE)
cat("\n✓ Saved training data to: data/bcDataClean.csv\n")

# ============================================================================
# SAVE SCALING PARAMETERS
# ============================================================================

# Calculate and save scaling parameters for SVM
feature_cols <- c("clump_thickness", "size_uniformity", "shape_uniformity",
                  "marginal_adhesion", "epithelial_size", "bare_nucleoli",
                  "bland_chromatin", "normal_nucleoli", "mitoses")

scaling_params <- list(
  means = sapply(synthetic_data[, feature_cols], mean),
  sds = sapply(synthetic_data[, feature_cols], sd)
)

saveRDS(scaling_params, "data/scaling_params.rds")
cat("✓ Saved scaling parameters to: data/scaling_params.rds\n")

# ============================================================================
# TRAIN AND SAVE RANDOM FOREST MODEL (OOB)
# ============================================================================

cat("\n=== Training Random Forest Model (OOB) ===\n")

# Train Random Forest with OOB estimation
rf_model <- randomForest(
  diagnosis ~ clump_thickness + size_uniformity + shape_uniformity + 
              marginal_adhesion + epithelial_size + bare_nucleoli + 
              bland_chromatin + normal_nucleoli + mitoses,
  data = synthetic_data,
  ntree = 100,
  mtry = 3,
  nodesize = 5,
  importance = TRUE,
  proximity = FALSE,
  keep.forest = TRUE,
  keep.inbag = TRUE
)

# Display model info
cat("Model Type: Random Forest\n")
cat("Number of trees:", rf_model$ntree, "\n")
cat("Out-of-Bag (OOB) Error Rate:", sprintf("%.2f%%", rf_model$err.rate[nrow(rf_model$err.rate), 1] * 100), "\n")
cat("\nVariable Importance (Mean Decrease Accuracy):\n")
print(rf_model$importance)

# Save the model
dir.create("models", showWarnings = FALSE)
saveRDS(rf_model, "models/rf_oob_model.rds")
cat("\n✓ Saved Random Forest model to: models/rf_oob_model.rds\n")

# ============================================================================
# TRAIN AND SAVE SVM MODEL (RBF KERNEL)
# ============================================================================

cat("\n=== Training SVM Model (RBF Kernel) ===\n")

# Scale data for SVM
scaled_data <- synthetic_data[, feature_cols]
scaled_data <- scale(scaled_data)

# Train SVM with RBF kernel
svm_model <- svm(
  x = scaled_data,
  y = synthetic_data$diagnosis,
  kernel = "radial",
  gamma = 0.1,
  cost = 1,
  probability = TRUE,
  scale = FALSE
)

cat("Model Type: Support Vector Machine (RBF Kernel)\n")
cat("Total Support Vectors:", nrow(svm_model$SV), "\n")
cat("Class Distribution in SV:\n")
print(table(svm_model$decision.values))

# Save the model
saveRDS(svm_model, "models/svm_model.rds")
cat("\n✓ Saved SVM model to: models/svm_model.rds\n")

# ============================================================================
# TEST PREDICTIONS
# ============================================================================

cat("\n=== Testing Model Predictions ===\n")

# Create test patient data
test_patient <- data.frame(
  clump_thickness = 5,
  size_uniformity = 5,
  shape_uniformity = 5,
  marginal_adhesion = 5,
  epithelial_size = 5,
  bare_nucleoli = 5,
  bland_chromatin = 5,
  normal_nucleoli = 5,
  mitoses = 5
)

# Test RF prediction
cat("Random Forest Prediction (Normal values):\n")
rf_pred <- predict(rf_model, test_patient, type = "class")
rf_prob <- predict(rf_model, test_patient, type = "prob")
cat("  Class:", as.character(rf_pred), "\n")
cat("  Probability of Malignant:", sprintf("%.1f%%", rf_prob[, "Malignant"] * 100), "\n")

# Test SVM prediction
cat("\nSVM Prediction (Normal values):\n")
test_patient_scaled <- scale(test_patient, 
                             center = scaling_params$means,
                             scale = scaling_params$sds)
svm_pred <- predict(svm_model, test_patient_scaled)
cat("  Class:", as.character(svm_pred), "\n")

# Test high-risk patient
test_patient_high_risk <- data.frame(
  clump_thickness = 8,
  size_uniformity = 8,
  shape_uniformity = 8,
  marginal_adhesion = 7,
  epithelial_size = 7,
  bare_nucleoli = 8,
  bland_chromatin = 8,
  normal_nucleoli = 7,
  mitoses = 6
)

cat("\nRandom Forest Prediction (High-risk values):\n")
rf_pred_hr <- predict(rf_model, test_patient_high_risk, type = "class")
rf_prob_hr <- predict(rf_model, test_patient_high_risk, type = "prob")
cat("  Class:", as.character(rf_pred_hr), "\n")
cat("  Probability of Malignant:", sprintf("%.1f%%", rf_prob_hr[, "Malignant"] * 100), "\n")

# ============================================================================
# FINAL SUMMARY
# ============================================================================

cat("\n=== Setup Complete ===\n")
cat("✓ Created synthetic training data: data/bcDataClean.csv\n")
cat("✓ Saved scaling parameters: data/scaling_params.rds\n")
cat("✓ Trained Random Forest model: models/rf_oob_model.rds\n")
cat("✓ Trained SVM model: models/svm_model.rds\n\n")
cat("The Shiny app is now ready to run!\n")
cat("In RStudio, open app.R and click 'Run App' or run: shiny::runApp()\n")
