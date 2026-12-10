# Author: Tiffany Lin
# Data Science Capstone: MBTA weather and ridership
# Shiny app: how much does each station's ridership change in rain or snow?
#
# What it shows: for each of 71 MBTA gated stations, the estimated % change in
# daily entries per inch of rain (or snow), with its 95% confidence interval.
# The estimates come from a separate regression for each station (log daily
# entries on weather, day of week, holidays, season, temperature and trend;
# Newey-West intervals). See 02_models_and_figures.ipynb.
#
# Individuals: stations (map and estimate plot) and station-days (raw plot).
#
# To run: open this file in RStudio and click "Run App", or in the R console:
#   shiny::runApp("shiny_app")
# Packages: install.packages(c("shiny", "leaflet", "dplyr", "ggplot2", "readr", "scales"))

# Attaching the necessary packages
library(shiny)    # interactive app
library(leaflet)  # interactive map
library(dplyr)    # data wrangling
library(ggplot2)  # plots
library(readr)    # reading CSVs
library(scales)   # color scales and number formats

# 0. Data (both files are made by the project notebooks)

# One row per station: estimates, intervals, coordinates, typical ridership
stations <- read_csv("data/station_weather_sensitivity_geo.csv", show_col_types = FALSE)

# One row per station-day: entries and that day's weather category
days <- read_csv("data/station_weather_days.csv", show_col_types = FALSE) |>
  filter(day_type != "Holiday") |>
  mutate(weather = factor(weather, levels = c("Dry or light",
                                              "Rain (0.25 in. or more)",
                                              "Snow (1 in. or more)")))

# Colors: blue for drops (darker = bigger), light gray at zero, orange for rises
blue_dark <- "#08306b"; blue_mid <- "#4292c6"; gray_zero <- "#f0f0f0"; orange <- "#e6550d"
ink <- "#13353a"; muted <- "#6b6b6b"

make_palette <- function(values) {
  vmin <- min(floor(min(values)), -1)
  vmax <- max(ceiling(max(values)), 1)
  ramp <- gradient_n_pal(c(blue_dark, blue_mid, gray_zero, orange),
                         values = rescale(c(vmin, vmin / 2, 0, vmax)))
  colorNumeric(ramp, domain = c(vmin, vmax))
}

# Pick the columns for rain or snow, and flag intervals that include zero
weather_cols <- function(df, w) {
  df |>
    mutate(est = .data[[paste0(w, "_pct")]],
           lo  = .data[[paste0(w, "_lo")]],
           hi  = .data[[paste0(w, "_hi")]],
           includes_zero = lo < 0 & hi > 0)
}

# 1. Building the UI (user interface)

ui <- fluidPage(
  tags$head(tags$style(HTML("
    body { color: #13353a; }
    .summary { background: #d5eef0; border-radius: 12px; padding: 14px 18px; font-size: 15px; }
    .summary b.big { font-size: 26px; }
    .note { color: #6b6b6b; font-size: 13px; }
  "))),
  titlePanel("How each MBTA station changes in bad weather"),
  sidebarLayout(
    sidebarPanel(
      width = 3,
      radioButtons("weather", "Weather:",
                   choices = c("Rain (per inch)" = "rain", "Snow (per inch)" = "snow")),
      selectInput("station", "Station (or click one on the map):",
                  choices = sort(stations$station), selected = "Assembly"),
      radioButtons("day_type", "Days shown in the bottom-right plot:",
                   choices = c("Weekdays" = "Weekday", "Weekends" = "Weekend")),
      checkboxInput("fade", "Fade stations whose 95% interval includes zero", value = TRUE),
      hr(),
      p(class = "note",
        "Circle size = median daily entries. Color = estimated % change in a station's daily",
        "entries per inch of rain or snow, holding day of week, holidays, season, temperature,",
        "the other weather variable and the long-run trend fixed."),
      p(class = "note",
        "Data: MBTA Gated Station Entries and NOAA daily weather at Boston Logan,",
        "October 2024 to September 2026. These are associations, not causal effects.")
    ),
    mainPanel(
      width = 9,
      leafletOutput("map", height = "460px"),
      br(),
      uiOutput("summary"),
      br(),
      fluidRow(
        column(6, plotOutput("ranked", height = "320px")),
        column(6, plotOutput("raw", height = "320px"))
      )
    )
  )
)

# 2. Creating the server: what the app does

server <- function(input, output, session) {

  # The station table with the chosen weather's estimate in est / lo / hi
  st <- reactive(weather_cols(stations, input$weather))

  weather_word <- reactive(if (input$weather == "rain") "rain" else "snow")

  # 2a. Map: drawn once, then recolored when the weather choice changes
  output$map <- renderLeaflet({
    leaflet(options = leafletOptions(minZoom = 10)) |>
      addProviderTiles(providers$Esri.WorldGrayCanvas, group = "Light gray") |>
      addTiles(group = "Street map") |>
      setView(lng = -71.075, lat = 42.352, zoom = 11) |>
      addLayersControl(baseGroups = c("Light gray", "Street map"),
                       options = layersControlOptions(collapsed = TRUE))
  })

  observe({
    d <- st() |> arrange(desc(median_entries))   # big circles first, small ones on top
    pal <- make_palette(d$est)
    faded <- input$fade & d$includes_zero
    leafletProxy("map", data = d) |>
      clearGroup("stations") |>
      clearControls() |>
      addCircleMarkers(
        lng = ~lon, lat = ~lat, layerId = ~station, group = "stations",
        radius = ~4 + 14 * sqrt(median_entries / max(median_entries)),
        fillColor = ~pal(est), fillOpacity = ifelse(faded, 0.35, 0.9),
        color = ifelse(faded, "#555555", ink), weight = 1.5,
        dashArray = ifelse(faded, "4", NA),
        label = ~sprintf("%s: %+.1f%% per inch", station, est)
      ) |>
      addLegend("bottomright", pal = pal, values = ~est, opacity = 0.9,
                title = paste0("% change per<br>inch of ", weather_word()),
                labFormat = labelFormat(suffix = "%"))
  })

  # Clicking a station on the map selects it in the dropdown
  observeEvent(input$map_marker_click, {
    id <- input$map_marker_click$id
    if (!is.null(id) && id %in% stations$station) {
      updateSelectInput(session, "station", selected = id)
    }
  })

  # A dark ring marks the selected station
  observe({
    s <- stations |> filter(station == input$station)
    leafletProxy("map") |>
      clearGroup("highlight") |>
      addCircleMarkers(data = s, lng = ~lon, lat = ~lat, group = "highlight",
                       radius = 22, fill = FALSE, color = "#000000", weight = 3)
  })

  # 2b. Summary card for the selected station
  output$summary <- renderUI({
    s <- st() |> filter(station == input$station)
    direction <- if (s$est < 0) "fewer" else "more"
    certainty <- if (s$includes_zero) {
      "The 95% interval includes zero, so this station's change can't be told apart from no change."
    } else {
      "The 95% interval excludes zero."
    }
    typical <- median(st()$est)
    div(class = "summary",
        HTML(sprintf(
          "<b>%s</b> (%s) &middot; typical day: %s entries<br>
           Each inch of %s is associated with <b class='big'>%.1f%% %s</b> daily entries
           (95%% CI %+.1f%% to %+.1f%%). %s The median across all %d stations is %+.1f%%.",
          s$station, s$line, comma(round(s$median_entries)), weather_word(),
          abs(s$est), direction, s$lo, s$hi, certainty, nrow(stations), typical)))
  })

  # 2c. Where the selected station sits among all stations
  output$ranked <- renderPlot({
    d <- st() |> arrange(est) |> mutate(rank = row_number(), selected = station == input$station)
    sel <- filter(d, selected)
    ggplot(d, aes(x = rank, y = est)) +
      geom_hline(yintercept = 0, color = muted) +
      geom_linerange(aes(ymin = lo, ymax = hi), color = "#9ecae1", linewidth = 0.8) +
      geom_point(color = blue_mid, size = 1.8) +
      geom_linerange(data = sel, aes(ymin = lo, ymax = hi), color = orange, linewidth = 1.6) +
      geom_point(data = sel, color = orange, size = 3.5) +
      annotate("text", x = sel$rank, y = sel$hi, label = sel$station,
               vjust = -0.6, color = ink, fontface = "bold", size = 4) +
      labs(title = paste0("All ", nrow(d), " stations, ordered by estimated change"),
           subtitle = "Dots = estimates; lines = 95% intervals. Many overlap, so the order isn't definitive.",
           x = "Stations (largest drop to largest rise)",
           y = paste0("% change per inch of ", weather_word())) +
      scale_y_continuous(labels = label_number(suffix = "%")) +
      theme_minimal(base_size = 13) +
      theme(axis.text.x = element_blank(), panel.grid.major.x = element_blank(),
            panel.grid.minor = element_blank(), plot.title = element_text(face = "bold"),
            plot.subtitle = element_text(color = muted, size = 10.5))
  })

  # 2d. The selected station's actual daily entries by weather (unadjusted)
  output$raw <- renderPlot({
    d <- days |> filter(station == input$station, day_type == input$day_type)
    meds <- d |> group_by(weather) |>
      summarise(med = median(entries), n = n(), .groups = "drop")
    highlight <- if (input$weather == "rain") "Rain (0.25 in. or more)" else "Snow (1 in. or more)"
    # Axis labels carry each group's median and number of days
    short <- c("Dry or light" = "Dry or light", "Rain (0.25 in. or more)" = "Rain 0.25 in.+",
               "Snow (1 in. or more)" = "Snow 1 in.+")
    lab <- setNames(sprintf("%s\nmedian %s\n(%d days)", short[as.character(meds$weather)],
                            comma(round(meds$med)), meds$n), as.character(meds$weather))
    axis_labels <- function(x) ifelse(x %in% names(lab), lab[x], short[x])
    ggplot(d, aes(x = weather, y = entries)) +
      geom_jitter(aes(color = weather == highlight), width = 0.25, height = 0,
                  alpha = 0.45, size = 1.6, show.legend = FALSE) +
      geom_crossbar(data = meds, aes(y = med, ymin = med, ymax = med),
                    width = 0.6, color = ink, linewidth = 0.6) +
      scale_color_manual(values = c(`FALSE` = "#9aa5a7", `TRUE` = blue_mid)) +
      scale_x_discrete(labels = axis_labels, drop = FALSE) +
      scale_y_continuous(labels = comma, limits = c(0, NA)) +
      labs(title = paste0(input$station, ": daily entries by weather"),
           subtitle = paste0(input$day_type, "s only; each point is one day. Raw comparison, not adjusted for season or trend."),
           x = NULL, y = "Gated entries per day") +
      theme_minimal(base_size = 13) +
      theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank(),
            plot.title = element_text(face = "bold"),
            plot.subtitle = element_text(color = muted, size = 10.5))
  })
}

# 3. Running the app
shinyApp(ui = ui, server = server)
