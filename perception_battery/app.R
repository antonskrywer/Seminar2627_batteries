# Wahrnehmungsbatterie (Seminar "Musikalische Entwicklung und ihre Messbarkeit", WS 26/27)
#
# Hausaufgabe: drei adaptive Hörtests (IRT) nacheinander, Längen wie in der
# JMS-Batterie (jmsbattery 0.3.0):
#   BAT  Beat-Wahrnehmung       cabat::cabat()  20 Items  -> BAT$ability
#   RAT  Rhythmuswahrnehmung    RAT::RAT()      14 Items  -> RAT$ability
#   MPT  Intonationswahrnehmung mpt::mpt()      20 Items  -> MPT$ability
# Ablauf: Matrikelnummer, Begrüßung, Kopfhörer-Hinweis, Lautstärke, dann je
# Test eine Zwischenseite "Teil x von 3" und der Test mit Übung. Am Ende
# speichern (complete = TRUE) und Rückmeldung als Prozentrang je Test.
#
# Fortsetzen: Gibt jemand dieselbe Matrikelnummer erneut ein und ist die
# letzte Sitzung nicht beendet und höchstens resume_days Tage alt, geht es
# beim ersten noch nicht gespeicherten Test weiter (dieser beginnt von vorn).
# Sonst beginnt ein neuer Durchgang. Logik übernommen aus jmsbattery 0.3.1
# (R/resume.R, R/pages.R): psychTestR setzt sonst am rohen Element-Index
# fort, der nach einem Paket-Update auf ein falsches Element zeigen kann.
#
# Start: shiny::runApp("perception_battery")

library(psychTestR)

# ---- Einstellungen ----
num_items   <- c(BAT = 20L, RAT = 14L, MPT = 20L)
resume_days <- 7
# Nur zum lokalen Durchklicken: PERCEPTION_DEBUG=TRUE -> je Test 1 Item.
if (identical(Sys.getenv("PERCEPTION_DEBUG"), "TRUE")) num_items[] <- 1L

# Admin-Passwort aus der Umgebungsvariable PROTOCOL_ADMIN_PASSWORD (auf dem
# Server in /home/shiny/.Renviron), wie bei den Lernprotokollen. Ohne Variable
# gilt ein zufälliges Passwort, das Admin-Panel ist dann nicht erreichbar.
admin_password <- Sys.getenv("PROTOCOL_ADMIN_PASSWORD")
if (admin_password == "") admin_password <- paste(sample(c(letters, 0:9), 24, TRUE), collapse = "")

# ---- Dictionary ----
dict_df <- read.csv2("perception_battery_dict.csv", fileEncoding = "UTF-8",
                     stringsAsFactors = FALSE)
battery_dict <- i18n_dict$new(dict_df)
de <- function(x) new_timeline(x, dict = battery_dict)

# Übersetzung zur Test time (in reactive_page/final_page wirkt i18n() nicht
# mehr, weil der Dictionary-Kontext nur beim Aufbau besteht).
tr <- function(key, sub = character()) {
  txt <- dict_df$de[dict_df$key == key]
  stopifnot(length(txt) == 1L)
  for (k in names(sub)) txt <- gsub(sprintf("{{%s}}", k), sub[[k]], txt, fixed = TRUE)
  shiny::HTML(txt)
}

# ---- Fortsetzen an einem stabilen Punkt (aus jmsbattery R/resume.R) ----
# Die Batterie besteht aus Einheiten (je ein Test). Jede beginnt mit einem
# unsichtbaren Resume-Punkt und endet mit dem Speichern der Ergebnisdatei.
resume_point <- function(id) {
  elt <- code_block(function(...) NULL)
  attr(elt, "perception_resume_point") <- id
  elt
}

find_resume_points <- function(elts, language = "de") {
  ids <- vapply(elts$get(language), function(e) {
    id <- attr(e, "perception_resume_point")
    if (is.null(id)) NA_character_ else id
  }, character(1))
  stats::setNames(which(!is.na(ids)), ids[!is.na(ids)])
}

# Ergebnis-Sektionen der zuletzt gespeicherten Ergebnisdatei der Sitzung.
saved_sections <- function(state) {
  path <- state$passive$previous_save_path
  if (is.null(path) || !file.exists(path)) return(NULL)
  x <- tryCatch(readRDS(path), error = function(e) NULL)
  if (is.null(x)) return(NULL)
  setdiff(names(x), "session")
}

# Springt an den Anfang des ersten nicht gespeicherten Tests, verwirft die
# Antworten des abgebrochenen Tests und verlässt ein offenes Modul.
restart_at_unit <- function(state, points) {
  results <- state$passive$results
  done <- saved_sections(state)
  if (is.null(done)) done <- utils::head(names(results), -1L)
  done_pos <- which(names(points) %in% done)
  next_pos <- if (length(done_pos) == 0L) 1L else max(done_pos) + 1L
  if (next_pos > length(points)) return(NULL)
  target <- names(points)[next_pos]

  kept <- unclass(results)[names(results) %in% done]
  class(kept) <- "results"
  state$passive$results <- kept

  if (length(state$passive$parent_locals) > 0L) {
    state$passive$locals <- state$passive$parent_locals[[1L]]
    state$passive$parent_locals <- list()
  }
  state$passive$elt_index <- points[[target]]
  target
}

session_resumable <- function(p_id, opt) {
  data <- psychTestR:::safe_load_session(p_id, opt)
  if (is.null(data) || isTRUE(data$passive$globals$perception_finished)) return(FALSE)
  last_used <- psychTestR:::read_timestamp(opt, p_id)
  is.na(last_used) || difftime(Sys.time(), last_used, units = "days") <= resume_days
}

# Mit ?p_id= in der Adresse würde psychTestR beim Neuladen selbst am rohen
# Index fortsetzen und die ID-Seite umgehen.
remove_p_id_from_url <- function(state, session) {
  params <- psychTestR:::get_url_params(state)
  params$p_id <- NULL
  psychTestR:::set_url_params(params, session, state)
}

# ---- ID-Seite ----
# Eigene Seite statt get_p_id() (wie in den anderen Seminar-Batterien), hier
# mit der Fortsetzen-Regel von oben. Neue Sitzung: ID setzen, weiter.
id_page <- function(resume) page(
  ui = shiny::div(
    shiny::p(i18n("ENTER_ID")),
    shiny::p(i18n("ID_RESUME"), style = "font-size:90%;color:#666"),
    shiny::textInput("p_id", label = NULL, placeholder = "z.B. 10492817", width = "300px"),
    trigger_button("next", i18n("CONTINUE"))
  ),
  get_answer = function(input, ...) trimws(input$p_id),
  save_answer = FALSE,
  validate = function(answer, ...) {
    if (grepl("^[A-Za-z0-9_]{1,100}$", answer)) TRUE
    else "Bitte nur Ziffern und Buchstaben eingeben."
  },
  on_complete = function(state, session, opt, ...) {
    p_id <- answer(state)
    if (session_resumable(p_id, opt) &&
        psychTestR:::try_resume_session(p_id, state, session, opt,
                                        ask_to_confirm_resume = FALSE,
                                        reset_if_resume_fails = FALSE)) {
      restart_at_unit(state, resume$points)
      set_global("resumed", TRUE, state)
      state$reactive$admin <- FALSE
      remove_p_id_from_url(state, session)
      return(invisible(NULL))
    }
    state$passive$p_id <- p_id
    remove_p_id_from_url(state, session)
    psychTestR:::increment_elt_index(state)
  },
  next_elt = FALSE
)

# ---- Seiten ----
welcome_page <- function() one_button_page(
  shiny::div(shiny::h4(i18n("WELCOME_HEAD")), shiny::p(i18n("WELCOME_TEXT"))),
  button_text = i18n("CONTINUE")
)

headphones_page <- function() one_button_page(
  shiny::div(
    shiny::h4(i18n("HEADPHONES_HEAD")),
    shiny::tags$ul(style = "text-align:left;max-width:600px;margin:auto",
      shiny::tags$li(i18n("HEADPHONES_1")),
      shiny::tags$li(i18n("HEADPHONES_2")),
      shiny::tags$li(i18n("HEADPHONES_3")),
      shiny::tags$li(i18n("HEADPHONES_4"))
    )
  ),
  button_text = i18n("CONTINUE")
)

volume_page <- function() volume_calibration_page(
  url = "https://s3-eu-west-1.amazonaws.com/media.gold-msi.org/misc/audio/terminator.mp3",
  prompt = shiny::div(shiny::h4(i18n("VOLUME_HEAD")), shiny::p(i18n("VOLUME_TEXT"))),
  btn_play_prompt = i18n("PLAY"),
  button_text = i18n("CONTINUE")
)

# Nach dem Fortsetzen einmal die Lautstärke neu einstellen lassen.
volume_if_resumed <- function() join(
  conditional(function(state, ...) isTRUE(get_global("resumed", state)), volume_page()),
  code_block(function(state, ...) set_global("resumed", FALSE, state))
)

part_page <- function(num, test) one_button_page(
  shiny::div(shiny::h4(i18n("PART_HEAD", sub = c(num = num))), shiny::p(i18n(paste0("PART_", test)))),
  button_text = i18n("CONTINUE")
)

# ---- Rückmeldung ----
# Prozentrang aus dem IRT-Fähigkeitswert (WL-Schätzer) unter Annahme einer
# Standardnormalverteilung in der Kalibrierungsstichprobe.
percentile <- function(ability) {
  if (is.null(ability) || !is.finite(as.numeric(ability))) return(NA_integer_)
  as.integer(min(99, max(1, round(100 * stats::pnorm(as.numeric(ability))))))
}

feedback_page <- function() reactive_page(function(state, ...) {
  res <- as.list(get_results(state, complete = FALSE))
  rows <- lapply(names(num_items), function(test) {
    pr <- percentile(res[[test]][["ability"]])
    shiny::tags$tr(
      shiny::tags$td(tr(paste0("NAME_", test)), style = "padding:6px 16px;text-align:left"),
      shiny::tags$td(if (is.na(pr)) "–" else tr("FEEDBACK_ROW", c(pr = pr)),
                     style = "padding:6px 16px;text-align:left")
    )
  })
  final_page(shiny::div(
    shiny::h4(tr("FEEDBACK_HEAD")),
    shiny::p(tr("FEEDBACK_INTRO")),
    shiny::tags$table(style = "margin:auto", rows),
    shiny::p(tr("FEEDBACK_NOTE"), style = "font-size:90%;color:#666;max-width:600px;margin:16px auto"),
    shiny::p(tr("FEEDBACK_CLOSE"))
  ))
})

# ---- Timeline ----
save_partial <- de(elt_save_results_to_disk(complete = FALSE))
unit <- function(id, ...) join(de(resume_point(id)), ..., save_partial)

# Wird unten gefüllt, sobald die ganze Timeline steht; die ID-Seite nutzt es.
resume <- new.env()

elts <- join(
  de(join(id_page(resume), welcome_page(), headphones_page(), volume_page())),
  unit("BAT",
       de(join(volume_if_resumed(), part_page("1", "BAT"))),
       cabat::cabat(num_items = num_items[["BAT"]], take_training = TRUE, feedback = NULL)),
  unit("RAT",
       de(join(volume_if_resumed(), part_page("2", "RAT"))),
       RAT::RAT(num_items = num_items[["RAT"]], take_training = TRUE,
                with_welcome = TRUE, with_finish = FALSE, feedback = NULL)),
  unit("MPT",
       de(join(volume_if_resumed(), part_page("3", "MPT"))),
       mpt::mpt(num_items = num_items[["MPT"]], take_training = TRUE, feedback = NULL)),
  de(join(
    code_block(function(state, ...) set_global("perception_finished", TRUE, state)),
    elt_save_results_to_disk(complete = TRUE),
    feedback_page()
  ))
)
resume$points <- find_resume_points(elts)
stopifnot(identical(names(resume$points), names(num_items)))

make_test(
  elts,
  opt = test_options(
    title                 = battery_dict$translate("TITLE", "de"),
    admin_password        = admin_password,
    demo                  = FALSE,
    languages             = "de",
    logo                  = "uhh-logo.svg",
    logo_width            = "110px",
    logo_height           = "auto"
  )
)
