# Clinical Recommendations Module
# Generates clinician-appropriate guidance based on model predictions

# ============================================================================
# GENERATE CLINICAL RECOMMENDATIONS
# ============================================================================

#' Generate clinician-friendly recommendations based on prediction
#'
#' Provides structured, evidence-aligned recommendations for next steps
#' in patient management based on the predicted malignancy probability.
#'
#' @param prediction_result List with prediction results
#'
#' @return HTML string with recommendations
#'
get_clinical_recommendations <- function(prediction_result) {
  
  # Extract probability
  prob <- prediction_result$probability
  
  # Determine risk category
  if (prob >= INTERPRETATION_RULES$high_risk_threshold) {
    # High probability of malignancy (>= 0.7)
    return(format_recommendations(CLINICAL_MESSAGES$malignant_high, prob))
  } else if (prob >= INTERPRETATION_RULES$medium_risk_threshold) {
    # Medium-high probability of malignancy (0.5-0.7)
    return(format_recommendations(CLINICAL_MESSAGES$malignant_medium, prob))
  } else if (prob >= INTERPRETATION_RULES$low_risk_threshold) {
    # Benign findings (0.3-0.5)
    return(format_recommendations(CLINICAL_MESSAGES$benign_medium, prob))
  } else {
    # Low probability of malignancy (< 0.3)
    return(format_recommendations(CLINICAL_MESSAGES$benign_low, prob))
  }
}

# ============================================================================
# FORMAT RECOMMENDATIONS FOR DISPLAY
# ============================================================================

#' Format recommendation messages as HTML
#'
#' @param message_list List with title, message, and recommendations
#' @param probability Predicted probability value
#'
#' @return HTML string
#'
format_recommendations <- function(message_list, probability) {
  
  # Probability as percentage
  prob_pct <- sprintf("%.1f", probability * 100)
  
  # Build HTML
  html <- paste0(
    "<h5 style='color: #2c3e50; margin-top: 0;'>", 
    message_list$title, 
    "</h5>",
    
    "<p style='font-size: 14px; color: #34495e; margin-bottom: 15px;'>",
    message_list$message,
    " <strong>(Probability: ", prob_pct, "%)</strong>",
    "</p>",
    
    "<p style='font-weight: bold; color: #2c3e50; margin-bottom: 8px;'>",
    "Recommended Next Steps:",
    "</p>",
    
    "<ul style='color: #34495e; font-size: 14px;'>",
    paste0("<li>", message_list$recommendations, "</li>", collapse = ""),
    "</ul>",
    
    get_additional_guidance(probability)
  )
  
  return(HTML(html))
}

# ============================================================================
# ADDITIONAL CLINICAL GUIDANCE
# ============================================================================

#' Provide additional context-specific guidance
#'
#' @param probability Predicted probability value
#'
#' @return HTML string with additional guidance
#'
get_additional_guidance <- function(probability) {
  
  html <- ""
  
  # Add uncertainty note
  if (probability > 0.3 && probability < 0.7) {
    html <- paste0(
      html,
      "<div style='background-color: #fffacd; border-left: 4px solid #ffc107; ",
      "padding: 12px; margin-top: 15px; border-radius: 3px;'>",
      "<p style='margin: 0; font-size: 13px; color: #333;'>",
      "<strong>Note on Intermediate Results:</strong> ",
      "This prediction falls in an intermediate range. Clinical assessment, imaging findings, ",
      "and patient risk factors should heavily influence the final decision regarding further workup.",
      "</p></div>"
    )
  }
  
  # Add general disclaimer
  html <- paste0(
    html,
    "<div style='background-color: #f0f0f0; border-left: 4px solid #999; ",
    "padding: 12px; margin-top: 15px; border-radius: 3px;'>",
    "<p style='margin: 0; font-size: 12px; color: #555;'>",
    "<strong>Clinical Disclaimer:</strong> ",
    "This tool is designed to support, not replace, clinical judgment. ",
    "All recommendations should be integrated with clinical findings, patient history, ",
    "imaging results, and multidisciplinary team input as appropriate.",
    "</p></div>"
  )
  
  return(html)
}

# ============================================================================
# RISK STRATIFICATION
# ============================================================================

#' Stratify patient into risk category
#'
#' @param probability Predicted probability value
#'
#' @return Character string: risk category
#'
stratify_risk <- function(probability) {
  
  if (probability >= 0.9) {
    return("Very High Risk")
  } else if (probability >= 0.7) {
    return("High Risk")
  } else if (probability >= 0.5) {
    return("Intermediate-High Risk")
  } else if (probability >= 0.3) {
    return("Intermediate-Low Risk")
  } else if (probability >= 0.1) {
    return("Low Risk")
  } else {
    return("Very Low Risk")
  }
}

# ============================================================================
# FOLLOW-UP RECOMMENDATIONS BY RISK LEVEL
# ============================================================================

#' Get follow-up timing based on risk level
#'
#' Provides specific follow-up intervals for different risk categories
#'
#' @param probability Predicted probability value
#'
#' @return List with follow-up timing and context
#'
get_followup_timing <- function(probability) {
  
  followup_list <- list(
    very_high = list(
      timing = "Immediate/Urgent (within 1-2 weeks)",
      action = "Urgent referral for specialist evaluation and triple assessment",
      interval = "Not applicable - proceed directly to diagnosis"
    ),
    high = list(
      timing = "Urgent (within 2-4 weeks)",
      action = "Prompt referral for imaging and possible biopsy",
      interval = "After diagnostic workup, follow clinical/imaging recommendations"
    ),
    intermediate = list(
      timing = "Soon (within 4-8 weeks)",
      action = "Close clinical correlation required; imaging may be indicated",
      interval = "Re-evaluation in 1-3 months depending on findings"
    ),
    low = list(
      timing = "Routine (within 3-6 months)",
      action = "Standard screening interval or clinical follow-up as appropriate",
      interval = "Annual screening or per institutional protocol"
    ),
    very_low = list(
      timing = "Routine (per screening protocol)",
      action = "Continue standard screening practice",
      interval = "Annual or per institutional screening guidelines"
    )
  )
  
  if (probability >= 0.7) {
    return(followup_list$high)
  } else if (probability >= 0.5) {
    return(followup_list$intermediate)
  } else if (probability >= 0.3) {
    return(followup_list$intermediate)
  } else {
    return(followup_list$low)
  }
}

# ============================================================================
# IMAGING RECOMMENDATIONS
# ============================================================================

#' Recommend imaging studies based on prediction
#'
#' @param probability Predicted probability value
#' @param has_recent_imaging Logical: whether recent imaging exists
#'
#' @return Character vector with imaging recommendations
#'
get_imaging_recommendations <- function(probability, has_recent_imaging = FALSE) {
  
  recommendations <- character()
  
  if (probability >= 0.7) {
    recommendations <- c(
      "Urgent mammography if not recent (< 6 months)",
      "Ultrasound for further characterization",
      "MRI may be considered for better assessment of extent"
    )
  } else if (probability >= 0.5) {
    recommendations <- c(
      "Mammography should be up to date (< 1 year)",
      "Ultrasound recommended to further characterize",
      "Compare to prior imaging if available"
    )
  } else if (probability >= 0.3) {
    recommendations <- c(
      "Correlate with recent imaging",
      "If no recent imaging, obtain mammography and/or ultrasound",
      "No urgent imaging needed if recent studies are benign"
    )
  } else {
    recommendations <- c(
      "Standard screening imaging per protocol",
      "No additional imaging urgently needed"
    )
  }
  
  return(recommendations)
}

# ============================================================================
# BIOPSY RECOMMENDATIONS
# ============================================================================

#' Recommend biopsy status based on prediction
#'
#' @param probability Predicted probability value
#' @param has_biopsy_done Logical: whether biopsy has been performed
#'
#' @return Character: biopsy recommendation
#'
get_biopsy_recommendation <- function(probability, has_biopsy_done = FALSE) {
  
  if (has_biopsy_done) {
    return("Biopsy already performed - consider results in context of this cytology prediction.")
  }
  
  if (probability >= 0.7) {
    return("BIOPSY STRONGLY RECOMMENDED - Tissue diagnosis is essential for definitive diagnosis and treatment planning.")
  } else if (probability >= 0.5) {
    return("Biopsy RECOMMENDED - Consider tissue diagnosis, especially if imaging correlates with high-risk features.")
  } else if (probability >= 0.3) {
    return("Biopsy OPTIONAL - Consider if imaging shows suspicious features or clinical examination is concerning.")
  } else {
    return("Biopsy not indicated based on low malignancy probability, unless clinically warranted.")
  }
}

# ============================================================================
# SUMMARY CLINICAL PATHWAY
# ============================================================================

#' Generate a structured clinical pathway for patient management
#'
#' Combines all recommendations into a cohesive management plan
#'
#' @param prediction_result List with prediction results
#' @param has_recent_imaging Logical: whether recent imaging exists
#' @param has_biopsy Logical: whether biopsy has been done
#'
#' @return HTML string with complete clinical pathway
#'
generate_clinical_pathway <- function(prediction_result, 
                                      has_recent_imaging = FALSE,
                                      has_biopsy = FALSE) {
  
  prob <- prediction_result$probability
  risk_category <- stratify_risk(prob)
  followup <- get_followup_timing(prob)
  imaging <- get_imaging_recommendations(prob, has_recent_imaging)
  biopsy <- get_biopsy_recommendation(prob, has_biopsy)
  
  # Build comprehensive pathway
  pathway_html <- paste0(
    "<div style='background-color: #f9f9f9; padding: 15px; border-radius: 5px;'>",
    
    "<h5>Patient Risk Stratification: ", risk_category, "</h5>",
    
    "<h6>Immediate Action:</h6>",
    "<p>", followup$timing, " - ", followup$action, "</p>",
    
    "<h6>Imaging Assessment:</h6>",
    "<ul>",
    paste0("<li>", imaging, "</li>", collapse = ""),
    "</ul>",
    
    "<h6>Tissue Diagnosis:</h6>",
    "<p>", biopsy, "</p>",
    
    "<h6>Follow-Up Plan:</h6>",
    "<p>", followup$interval, "</p>",
    
    "</div>"
  )
  
  return(HTML(pathway_html))
}

# ============================================================================
# SAFETY CHECKS AND WARNINGS
# ============================================================================

#' Check for any safety concerns in inputs
#'
#' @param patient_data Patient data
#' @param prediction_result Prediction results
#'
#' @return List with warnings if any
#'
check_clinical_safety <- function(patient_data, prediction_result) {
  
  warnings <- character()
  
  # Check for extreme values
  for (col in colnames(patient_data)) {
    value <- patient_data[[col]][1]
    
    if (value == 10) {
      warnings <- c(warnings, 
        paste("Maximum value (10/10) for", col, "- severe abnormality"))
    } else if (value == 1) {
      # Low values generally OK
    }
  }
  
  # Check for conflicting predictions
  if (prediction_result$probability > 0.5 && 
      sum(patient_data[1, ] > 7) == 0) {
    warnings <- c(warnings,
      "Malignant prediction despite mild feature values - verify data entry")
  }
  
  return(warnings)
}
