# QUICK START GUIDE
## Breast Cancer Cytology Screener

### ⚡ Quick Setup (5 minutes)

#### Step 1: Install Required Packages
Copy and paste this into your R console:

```R
packages <- c("shiny", "shinythemes", "DT", "ggplot2", "randomForest", "e1071", "tidyverse")
install.packages(packages)
```

#### Step 2: Generate Pre-trained Models
```R
# Set your working directory to the project folder
setwd("path/to/Breast Cancer Screener")

# Run the setup script to generate models
source("setup_models.R")
```

⏳ This will:
- Create sample training data
- Train Random Forest model
- Train SVM model
- Save all necessary files

✅ You should see messages like:
```
✓ Saved training data to: data/bcDataClean.csv
✓ Saved Random Forest model to: models/rf_oob_model.rds
✓ Saved SVM model to: models/svm_model.rds
```

#### Step 3: Run the Application
```R
shiny::runApp()
```

Or in RStudio:
1. Open `app.R`
2. Click the "Run App" button in the top-right corner

#### Step 4: Use the Application
1. **Adjust sliders** for the 9 cytological features (1-10 scale)
2. **Select model**: Random Forest (default) or SVM
3. **Click** "Generate Prediction"
4. **Review results**: prediction, probability, features, recommendations

---

### 📊 Feature Input Guide

Each feature is rated on a 1-10 scale:

| Feature | Rating 1-3 | Rating 4-6 | Rating 7-10 |
|---------|-----------|-----------|-----------|
| **Clump Thickness** | Single/thin | Intermediate | Multiple/thick |
| **Size Uniformity** | Uniform | Some variation | Highly varied |
| **Shape Uniformity** | Uniform | Some irregularity | Highly irregular |
| **Marginal Adhesion** | Strong | Intermediate | Weak/loose |
| **Epithelial Size** | Uniform | Variable | Highly variable |
| **Bare Nucleoli** | Absent/rare | Some present | Many present |
| **Bland Chromatin** | Fine | Intermediate | Coarse/irregular |
| **Normal Nucleoli** | Inconspicuous | Visible | Prominent/abnormal |
| **Mitoses** | Rare | Occasional | Frequent/abnormal |

---

### 🔍 Understanding Results

#### Predicted Classification
- **Benign** (Green): Low probability of malignancy
- **Malignant** (Red): High probability of malignancy

#### Malignancy Probability
- **< 30%**: Low risk - routine follow-up
- **30-50%**: Intermediate-low - consider imaging
- **50-70%**: Intermediate-high - imaging and possible biopsy
- **> 70%**: High risk - urgent referral and triple assessment

#### Top Contributing Features
Shows which of the 9 features most influenced the prediction for that patient.

#### Clinical Next Steps
Provides structured recommendations based on probability:
- If HIGH probability: urgent evaluation, imaging, biopsy consideration
- If LOW probability: routine follow-up, clinical correlation

---

### ⚙️ Troubleshooting

**Q: App won't start - "shiny package not found"**
A: Install packages:
```R
install.packages("shiny")
```

**Q: Error "Model file not found"**
A: Run the setup script first:
```R
source("setup_models.R")
```

**Q: Predictions are all the same/unrealistic**
A: Verify setup_models.R ran successfully and check models/ directory:
```R
file.exists("models/rf_oob_model.rds")  # Should be TRUE
file.exists("models/svm_model.rds")     # Should be TRUE
```

**Q: App runs but shows errors in red**
A: Check R console for detailed error messages. Common issues:
- Missing packages - install them
- Invalid input data - values must be 1-10
- Model corruption - rerun setup_models.R

---

### 📁 Project Files

After running `setup_models.R`, your folder should contain:

```
Breast Cancer Screener/
├── app.R                    ✅ Main application
├── config.R                 ✅ Settings
├── preprocessing.R          ✅ Data processing
├── model_utils.R            ✅ Prediction logic
├── feature_importance.R     ✅ Feature analysis
├── recommendations.R        ✅ Clinical guidance
├── setup_models.R           ✅ Model training
├── README.md                ✅ Full documentation
├── QUICK_START.md          (this file)
│
├── data/                    ✅ Created by setup_models.R
│   ├── bcDataClean.csv
│   └── scaling_params.rds
│
└── models/                  ✅ Created by setup_models.R
    ├── rf_oob_model.rds
    └── svm_model.rds
```

---

### 🚀 Key Features at a Glance

✅ **Two ML Models**
- Random Forest (default) - robust, interpretable
- SVM (alternative) - non-linear boundaries

✅ **Clinical Interface**
- 9 feature inputs with sliders
- Color-coded results (green/red)
- Risk-stratified recommendations

✅ **Interpretability**
- Feature importance rankings
- Probability scores (0-100%)
- Clinical risk categories

✅ **Clinical Guidance**
- Urgent vs routine follow-up
- Imaging recommendations
- Biopsy decision support

---

### 💡 Tips for Clinical Use

1. **Always integrate with imaging** - Use alongside mammography/ultrasound
2. **Consider clinical context** - Patient age, symptoms, prior history matter
3. **Review feature values** - Check if specific findings are driving prediction
4. **Seek expert review** - Unusual cases warrant pathology consultation
5. **Document decision** - Record model output and clinical reasoning

---

### 🔒 Important Disclaimers

⚠️ **This application:**
- Assists clinical decision-making (does NOT replace clinician judgment)
- Should be used with imaging and clinical findings
- Requires interpretation by qualified healthcare providers
- Is not a diagnostic device
- Predictions must be correlated with all available clinical information

---

### 📞 Getting Help

1. **Check R Console** - Error messages usually provide clues
2. **See Full README** - readme.md has detailed documentation
3. **Review Code Comments** - Each file has inline documentation
4. **Test with Sample Data** - setup_models.R creates test data

---

### ✨ You're Ready!

Your Breast Cancer Cytology Screener is now operational. 

Start predicting: `shiny::runApp()`

---

**Version 1.0** | Updated 2025
