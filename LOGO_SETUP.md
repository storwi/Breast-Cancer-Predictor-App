# Logo Setup Instructions

The Breast Cancer Cytology Screener now displays the Henley Business School logo in the header.

## To Add Your Logo:

1. **Create a `www` directory** in the project folder:
   - Folder path: `Breast Cancer Screener/www/`

2. **Place your logo file** in the `www` directory:
   - Recommended: `henley_logo.png` (PNG format)
   - Alternatively: `henley_logo.jpg` (JPG format)
   - Recommended dimensions: 200x100 pixels or similar aspect ratio
   - The app displays it at 80px height

3. **File name must match** the app configuration:
   - Currently looking for: `henley_logo.png`
   - If using different name/format, edit [app.R](app.R) line with the image reference

## Example Directory Structure:
```
Breast Cancer Screener/
├── app.R
├── config.R
├── ...
└── www/
    └── henley_logo.png  ← Place your logo here
```

## How Shiny Finds Static Files:

Shiny automatically serves files from the `www/` directory. So:
- File: `www/henley_logo.png`
- Reference: `src = "henley_logo.png"` (in app.R)

## Logo Specifications:

- **Format:** PNG, JPG, or other web image formats
- **Recommended size:** 200-300px wide, 80-100px tall
- **Background:** Transparent recommended (for PNG)
- **Display height:** Currently 80px (adjust in app.R if needed)

## If Logo Not Displaying:

1. Check that `www/` directory exists
2. Verify logo filename matches `henley_logo.png` in app.R
3. Check file format is supported (PNG/JPG)
4. Restart the Shiny app
5. Clear browser cache (Ctrl+Shift+Delete)

## To Customize Logo Size/Position:

Edit line in [app.R](app.R) with the image:
```R
img(src = "henley_logo.png", height = "80px", ...)
```

Change `height = "80px"` to your desired size.

---

**Note:** The app will still run without the logo, but will show a placeholder if the file is not found.
