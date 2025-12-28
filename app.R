# Breast Cancer Screener - RShiny Application
# Clinical-friendly interface for malignancy prediction using Random Forest (OOB) and SVM models

library(shiny)
library(shinythemes)
library(shinyjs)
library(DT)
library(ggplot2)

# Load configuration and utility modules
source("config.R")
source("preprocessing.R")
source("model_utils.R")
source("feature_importance.R")
source("recommendations.R")

# ============================================================================
# USER INTERFACE
# ============================================================================

ui <- fluidPage(
  theme = shinytheme("flatly"),
  
  # Initialize shinyjs for dynamic UI interactions
  shinyjs::useShinyjs(),
  
  # Custom CSS for clinical styling
  tags$head(
    tags$style(HTML("
      .header-section { 
        background-color: #2c3e50; 
        color: white; 
        padding: 20px; 
        margin-bottom: 20px;
        border-radius: 5px;
      }
      .result-box-benign {
        background-color: #d4edda;
        border: 2px solid #28a745;
        padding: 15px;
        margin: 10px 0;
        border-radius: 5px;
      }
      .result-box-malignant {
        background-color: #f8d7da;
        border: 2px solid #dc3545;
        padding: 15px;
        margin: 10px 0;
        border-radius: 5px;
      }
      .feature-box {
        background-color: #e7f3ff;
        border-left: 4px solid #0066cc;
        padding: 12px;
        margin: 10px 0;
        border-radius: 3px;
      }
      .recommendation-box {
        background-color: #fff3cd;
        border-left: 4px solid #ffc107;
        padding: 12px;
        margin: 10px 0;
        border-radius: 3px;
      }
      .metric-value {
        font-size: 24px;
        font-weight: bold;
        color: #2c3e50;
      }
      .slider-container {
        background-color: #f8f9fa;
        padding: 12px;
        margin: 8px 0;
        border-radius: 4px;
      }
    "))
  ),
  
  # Header
  div(class = "header-section",
    fluidRow(
      column(10,
        h1("Breast Cancer Cytology Screener", style = "margin-top: 0;"),
        p("Clinician-friendly malignancy prediction using machine learning models"),
        p(em("This tool assists clinical decision-making. All predictions should be correlated with clinical and imaging findings."), 
          style = "font-size: 12px; color: #ecf0f1;")
      ),
      column(2,
        div(style = "text-align: center;",
          # Henley Business School Logo
          img(src = "henley_logo.png", height = "80px", 
              alt = "Henley Business School Logo",
              style = "margin-top: 10px; display: block; margin-left: auto; margin-right: auto;"),
          # Author name
          p("Steph Naylor", style = "color: white; font-weight: bold; margin-top: 8px; margin-bottom: 0;")
        )
      )
    )
  ),
  
  fluidRow(
    # Input Panel
    column(4,
      wellPanel(
        h3("Patient Cytology Assessment", style = "color: #2c3e50;"),
        
        # Model Selection
        div(
          h4("Model Selection", style = "margin-top: 20px; color: #34495e;"),
          selectInput(
            "model_choice",
            label = "Select Prediction Model:",
            choices = list("Random Forest (OOB - Recommended)" = "rf",
                          "Support Vector Machine (RBF)" = "svm"),
            selected = "rf"
          ),
          helpText(em("Random Forest OOB is recommended for routine screening."))
        ),
        
        hr(),
        
        # Input Sliders for Features
        h4("Nuclear/Cellular Features (1-10 Scale)", style = "color: #34495e;"),
        
        div(class = "slider-container",
          sliderInput(
            "clump_thickness",
            label = "Clump Thickness:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "size_uniformity",
            label = "Size Uniformity:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "shape_uniformity",
            label = "Shape Uniformity:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "marginal_adhesion",
            label = "Marginal Adhesion:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "epithelial_size",
            label = "Single Epithelial Cell Size:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "bare_nucleoli",
            label = "Bare Nucleoli:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "bland_chromatin",
            label = "Bland Chromatin:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "normal_nucleoli",
            label = "Normal Nucleoli:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        div(class = "slider-container",
          sliderInput(
            "mitoses",
            label = "Mitoses:",
            min = 1, max = 10, value = 1, step = 1
          )
        ),
        
        hr(),
        
        # Predict Button
        actionButton(
          "predict_btn",
          label = "Generate Prediction",
          class = "btn-primary btn-lg",
          width = "100%",
          style = "margin-top: 20px; margin-bottom: 20px;"
        )
      )
    ),
    
    # Output Panel
    column(8,
      # Initial instruction message
      div(
        id = "initial_message",
        style = "background-color: #e8f4f8; border: 2px solid #0066cc; padding: 20px; margin-bottom: 20px; border-radius: 5px;",
        h4("Assessment Guidance", style = "color: #0066cc; margin-top: 0;"),
        p("Please complete the patient cytology assessment to predict malignancy based on the tissue cytology.",
          style = "font-size: 15px; color: #34495e; font-weight: 500;")
      ),
      
      # Prediction Result
      uiOutput("prediction_result"),
      
      # Feature Importance
      div(
        id = "feature_importance_section",
        style = "display: none;",
        h4("Feature Contributions", style = "color: #34495e; margin-top: 20px;"),
        div(class = "feature-box",
          uiOutput("feature_importance_text")
        )
      ),
      
      # Clinical Recommendations
      div(
        id = "recommendations_section",
        style = "display: none;",
        h4("Clinical Next Steps", style = "color: #34495e; margin-top: 20px;"),
        div(class = "recommendation-box",
          uiOutput("clinical_recommendations")
        )
      ),
      
      # Summary Statistics
      div(
        id = "summary_section",
        style = "display: none;",
        h4("Summary of Input Values", style = "color: #34495e; margin-top: 20px;"),
        DTOutput("input_summary_table")
      )
    )
  )
)

# ============================================================================
# SERVER LOGIC
# ============================================================================

server <- function(input, output, session) {
  
  # Reactive prediction results
  prediction_result <- eventReactive(input$predict_btn, {
    
    # Collect input values
    patient_data <- data.frame(
      clump_thickness = input$clump_thickness,
      size_uniformity = input$size_uniformity,
      shape_uniformity = input$shape_uniformity,
      marginal_adhesion = input$marginal_adhesion,
      epithelial_size = input$epithelial_size,
      bare_nucleoli = input$bare_nucleoli,
      bland_chromatin = input$bland_chromatin,
      normal_nucleoli = input$normal_nucleoli,
      mitoses = input$mitoses
    )
    
    # Get prediction from selected model
    model_type <- input$model_choice
    prediction <- get_prediction(patient_data, model_type)
    
    return(prediction)
  })
  
  # Render prediction result
  output$prediction_result <- renderUI({
    req(prediction_result())
    
    pred <- prediction_result()
    
    # Color coding based on malignancy probability
    is_malignant <- pred$predicted_class == "Malignant"
    result_class <- ifelse(is_malignant, "result-box-malignant", "result-box-benign")
    
    # Interpretation message
    prob_text <- paste0(sprintf("%.1f", pred$probability * 100), "%")
    
    interpretation <- if (is_malignant) {
      "High probability of malignancy — recommend urgent evaluation including imaging correlation and consider triple assessment (clinical examination, imaging, and biopsy)."
    } else {
      "Low probability of malignancy — findings are more consistent with benign cytology. Recommend routine follow-up with correlation to imaging and clinical examination."
    }
    
    div(class = result_class,
      div(
        h3("Predicted Classification", style = "margin-top: 0;"),
        p(
          span("Result: ", style = "font-weight: bold;"),
          span(pred$predicted_class, style = "color: #2c3e50; font-size: 20px; font-weight: bold;")
        ),
        p(
          span("Probability of Malignancy: ", style = "font-weight: bold;"),
          span(prob_text, style = "color: #2c3e50; font-size: 20px; font-weight: bold;")
        ),
        p(
          span("Model Used: ", style = "font-weight: bold;"),
          ifelse(
            input$model_choice == "rf",
            "Random Forest (Out-of-Bag)",
            "Support Vector Machine (RBF)"
          )
        ),
        hr(),
        h5("Clinical Interpretation:"),
        p(interpretation, style = "color: #34495e; font-size: 14px;")
      )
    )
  })
  
  # Show feature importance when prediction is made
  output$feature_importance_text <- renderUI({
    req(prediction_result())
    
    pred <- prediction_result()
    
    # Hide initial message when prediction is made
    shinyjs::hide("initial_message")
    
    # Create feature importance text
    importance_html <- HTML(
      paste(
        "<p><strong>Top Contributing Features (for this prediction):</strong></p>",
        "<ul>",
        paste0("<li>", pred$top_features, "</li>", collapse = ""),
        "</ul>",
        "<p style='font-size: 12px; color: #666;'>Features are ranked by their contribution to the model's prediction for this specific patient.</p>"
      )
    )
    
    importance_html
  })
  
  # Show feature importance section when prediction is made
  observeEvent(input$predict_btn, {
    shinyjs::addClass(id = "feature_importance_section", class = "", asis = TRUE)
    runjs("$('#feature_importance_section').show();")
  })
  
  # Show clinical recommendations when prediction is made
  output$clinical_recommendations <- renderUI({
    req(prediction_result())
    
    pred <- prediction_result()
    recommendations <- get_clinical_recommendations(pred)
    
    HTML(recommendations)
  })
  
  # Show recommendations section when prediction is made
  observeEvent(input$predict_btn, {
    runjs("$('#recommendations_section').show();")
  })
  
  # Show summary table when prediction is made
  output$input_summary_table <- renderDT({
    req(input$predict_btn)
    
    summary_df <- data.frame(
      Feature = c("Clump Thickness", "Size Uniformity", "Shape Uniformity",
                  "Marginal Adhesion", "Epithelial Size", "Bare Nucleoli",
                  "Bland Chromatin", "Normal Nucleoli", "Mitoses"),
      Value = c(input$clump_thickness, input$size_uniformity, input$shape_uniformity,
                input$marginal_adhesion, input$epithelial_size, input$bare_nucleoli,
                input$bland_chromatin, input$normal_nucleoli, input$mitoses)
    )
    
    datatable(
      summary_df,
      options = list(
        paging = FALSE,
        searching = FALSE,
        ordering = FALSE,
        info = FALSE,
        dom = 't'
      ),
      rownames = FALSE
    )
  })
  
  # Show summary section when prediction is made
  observeEvent(input$predict_btn, {
    runjs("$('#summary_section').show();")
  })
}

# ============================================================================
# RUN THE APPLICATION
# ============================================================================

shinyApp(ui = ui, server = server)
