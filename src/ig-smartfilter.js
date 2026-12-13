/*!
 * IG Smart Filter 1.0 - natural-language filters for Oracle APEX Interactive Grids
 * Author: Mohamed Ezzin Mahmoudi - MIT License
 *
 * The AI returns a validated list of filters (never SQL). They are applied with the
 * native Interactive Grid filter API, so users can review and edit them as usual.
 */
(function (apex, $) {
  "use strict";

  const MAX_HINTS = 12;      // max distinct sample values sent per text column
  const MAX_HINT_LENGTH = 40;

  const TEXT = {
    en: {
      placeholder: "Describe what you are looking for, e.g. high priority tasks in IT not completed",
      label: "Filter the grid with a sentence",
      submit: "Filter",
      clear: "Clear",
      thinking: "Interpreting your request…",
      applied: "Filters applied",
      none: "No matching filter was found. Try rephrasing your request.",
      cleared: "Filters cleared.",
      unsaved: "Save or cancel your changes in the grid first.",
      error: "Something went wrong. Please try again.",
      clearFilters: "Clear AI filters",
      try: "Try:"
    },
    fr: {
      placeholder: "Décrivez ce que vous cherchez, ex. tâches prioritaires en IT non terminées",
      label: "Filtrer la grille avec une phrase",
      submit: "Filtrer",
      clear: "Effacer",
      thinking: "Interprétation de votre demande…",
      applied: "Filtres appliqués",
      none: "Aucun filtre correspondant. Essayez de reformuler votre demande.",
      cleared: "Filtres supprimés.",
      unsaved: "Enregistrez ou annulez d'abord vos modifications dans la grille.",
      error: "Une erreur est survenue. Veuillez réessayer.",
      clearFilters: "Effacer les filtres IA",
      try: "Essayez :"
    }
  };

  const OPERATOR_LABEL = {
    EQ: "=", NEQ: "≠", LT: "<", LTE: "≤", GT: ">", GTE: "≥",
    C: "contains", NC: "does not contain", S: "starts with",
    IN: "in", NIN: "not in", N: "is empty", NN: "is not empty",
    BETWEEN: "between", LAST: "in the last", NEXT: "in the next"
  };
  const UNIT_LABEL = { D: "days", W: "weeks", M: "months", Y: "years" };

  const esc = (s) => apex.util.escapeHTML(String(s == null ? "" : s));
  const stripTags = (s) => String(s || "").replace(/<[^>]*>/g, "").trim();

  function formatValue(f) {
    const v = f.value || "";
    const fmtDate = (d) => /^\d{14}$/.test(d) ? d.slice(0, 4) + "-" + d.slice(4, 6) + "-" + d.slice(6, 8) : d;
    if (f.operator === "BETWEEN") {
      const [a, b] = v.split("~");
      return f.dataType === "DATE" ? fmtDate(a) + " – " + fmtDate(b) : a + " – " + b;
    }
    if (f.operator === "LAST" || f.operator === "NEXT") {
      const [n, u] = v.split("~");
      return n + " " + (UNIT_LABEL[u] || u);
    }
    if (f.operator === "IN" || f.operator === "NIN") return v.split("\u0001").join(", ");
    return f.dataType === "DATE" ? fmtDate(v) : v;
  }

  function waitForGrid(regionId, done, attempt = 0) {
    const region = apex.region(regionId);
    if (region && region.type === "InteractiveGrid") {
      done(region);
    } else if (attempt < 50) {
      setTimeout(() => waitForGrid(regionId, done, attempt + 1), 100);
    } else {
      apex.debug.error("IG Smart Filter: region '" + regionId + "' is not an Interactive Grid.");
    }
  }

  function SmartFilter(region, settings) {
    this.region = region;
    this.ig$ = region.widget();
    this.settings = settings;
    this.t = TEXT[settings.language] || TEXT.en;
    this.hints = {};
    this.busy = false;
    this.render();
  }

  SmartFilter.prototype = {
    render() {
      const t = this.t;
      const id = this.region.element.attr("id") + "_igsf";
      const examples = String(this.settings.examples || "")
        .split(/\r?\n/).map((s) => s.trim()).filter(Boolean).slice(0, 6);

      this.$root = $(
        '<div class="igsf" role="search">' +
          '<form class="igsf-bar" novalidate>' +
            '<span class="igsf-spark fa fa-magic" aria-hidden="true"></span>' +
            '<label class="u-VisuallyHidden" for="' + id + '">' + esc(t.label) + "</label>" +
            '<input id="' + id + '" class="igsf-input" type="text" maxlength="500" autocomplete="off" placeholder="' +
              esc(this.settings.placeholder || t.placeholder) + '">' +
            '<button type="button" class="igsf-clear" title="' + esc(t.clear) + '" aria-label="' + esc(t.clear) + '" hidden>' +
              '<span class="fa fa-times" aria-hidden="true"></span></button>' +
            '<button type="submit" class="t-Button t-Button--hot igsf-submit"><span class="t-Button-label">' + esc(t.submit) + "</span></button>" +
          "</form>" +
          (examples.length
            ? '<div class="igsf-examples"><span class="igsf-examples-label">' + esc(t.try) + "</span>" +
              examples.map((e) => '<button type="button" class="igsf-chip">' + esc(e) + "</button>").join("") + "</div>"
            : "") +
          '<div class="igsf-status" aria-live="polite"></div>' +
        "</div>"
      );

      this.ig$.before(this.$root);
      this.$input = this.$root.find(".igsf-input");
      this.$status = this.$root.find(".igsf-status");
      this.$clear = this.$root.find(".igsf-clear");

      this.$root.on("submit", ".igsf-bar", (e) => { e.preventDefault(); this.ask(this.$input.val()); });
      this.$root.on("click", ".igsf-chip", (e) => {
        const q = $(e.currentTarget).text();
        this.$input.val(q).trigger("input");
        this.ask(q);
      });
      this.$root.on("input", ".igsf-input", () => this.$clear.prop("hidden", !this.$input.val()));
      this.$clear.on("click", () => { this.$input.val("").trigger("input").trigger("focus"); });
      this.$root.on("click", ".igsf-reset", () => this.apply([], null, true));
    },

    gridModel() {
      try {
        const view = this.ig$.interactiveGrid("getViews", "grid") || this.ig$.interactiveGrid("getCurrentView");
        return view && view.model;
      } catch (e) {
        return null;
      }
    },

    // Describe the filterable columns; text columns get a few sample values as hints.
    columns() {
      const config = this.ig$.interactiveGrid("option", "config");
      const model = this.gridModel();
      const cols = [];

      (config.columns || []).forEach((col) => {
        const label = stripTags(col.label || (col.heading && col.heading.heading));
        if (!col.name || !label || col.specialType || col.virtual) return;
        if (col.features && col.features.filter === false) return;

        const type = String((col.filter && col.filter.dataType) || col.dataType || "VARCHAR2").toUpperCase();
        const entry = { name: col.name, label: label, type: type };

        if (type === "VARCHAR2" && model) {
          const seen = this.hints[col.name] || (this.hints[col.name] = new Set());
          model.forEach((rec) => {
            let v = model.getValue(rec, col.name);
            if (v && typeof v === "object") v = v.d != null ? v.d : v.v;
            if (v != null && v !== "" && String(v).length <= MAX_HINT_LENGTH && seen.size <= MAX_HINTS) seen.add(String(v));
          });
          if (seen.size > 0 && seen.size <= MAX_HINTS) entry.samples = Array.from(seen);
        }
        cols.push(entry);
      });
      return cols;
    },

    ask(question) {
      question = String(question || "").trim();
      if (!question || this.busy) return;

      const model = this.gridModel();
      if (model && model.isChanged && model.isChanged()) {
        this.message(this.t.unsaved, "warning");
        return;
      }

      this.busy = true;
      this.$root.addClass("is-busy");
      this.message('<span class="igsf-dots" aria-hidden="true"><i></i><i></i><i></i></span>' + esc(this.t.thinking), "info", true);

      apex.server.plugin(this.settings.ajaxIdentifier, {
        x01: question,
        p_clob_01: JSON.stringify(this.columns())
      }).then((res) => {
        if (!res || !res.success) {
          this.message((res && res.message) || this.t.error, "error");
          return;
        }
        if (!res.filters.length && !res.search) {
          this.message(this.t.none, "warning");
          return;
        }
        this.apply(res.filters, res.search);
        this.showResult(res);
      }).catch((err) => {
        apex.debug.error("IG Smart Filter", err);
        this.message(this.t.error, "error");
      }).always(() => {
        this.busy = false;
        this.$root.removeClass("is-busy");
      });
    },

    // Replace the current filters with the new ones, refreshing the grid once.
    apply(filters, search, announceClear) {
      const ig$ = this.ig$;
      const existing = (ig$.interactiveGrid("getFilters") || [])
        .filter((f) => f.id && f.operation !== "d")
        .map((f) => f.id);

      const steps = [];
      existing.forEach((fid) => steps.push((opts) => ig$.interactiveGrid("deleteFilter", fid, opts)));
      filters.forEach((f) => steps.push((opts) => ig$.interactiveGrid("addFilter", {
        type: "column",
        columnType: "column",
        columnName: f.columnName,
        operator: f.operator,
        value: f.value || "",
        isCaseSensitive: false
      }, opts)));
      if (search) {
        steps.push((opts) => ig$.interactiveGrid("addFilter", { type: "row", value: search, isCaseSensitive: false }, opts));
      }

      steps.forEach((step, i) => {
        const last = i === steps.length - 1;
        step({ save: last, refreshData: last, skipNoChangesCheck: true });
      });

      if (announceClear) {
        this.message(esc(this.t.cleared), "info", true);
      }
    },

    showResult(res) {
      const chips = res.filters.map((f) =>
        '<li class="igsf-filter"><strong>' + esc(f.label) + "</strong> " +
        esc(OPERATOR_LABEL[f.operator] || f.operator) +
        (f.operator === "N" || f.operator === "NN" ? "" : " <span>" + esc(formatValue(f)) + "</span>") + "</li>"
      );
      if (res.search) chips.push('<li class="igsf-filter"><span class="fa fa-search" aria-hidden="true"></span> <span>' + esc(res.search) + "</span></li>");

      this.message(
        '<div class="igsf-result">' +
          '<span class="igsf-result-title"><span class="fa fa-check-circle" aria-hidden="true"></span>' +
            esc(res.summary || this.t.applied) + "</span>" +
          '<ul class="igsf-filters">' + chips.join("") + "</ul>" +
          '<button type="button" class="igsf-reset">' + esc(this.t.clearFilters) + "</button>" +
        "</div>",
        "success",
        true
      );
    },

    message(html, kind, isHtml) {
      this.$status
        .attr("data-kind", kind)
        .html(isHtml ? html : esc(html));
    }
  };

  // Entry point called by the dynamic action (render procedure: function_name)
  window.igSmartFilterInit = function (settings) {
    const da = this || {};
    let regionId = settings && settings.regionId;

    if (!regionId && da.affectedElements && da.affectedElements.length) {
      regionId = da.affectedElements.first().attr("id");
    }
    if (!regionId) {
      const first = $(".a-IG").closest(".js-apex-region").first();
      regionId = first.attr("id");
    }
    if (!regionId) {
      apex.debug.error("IG Smart Filter: no Interactive Grid region found.");
      return;
    }
    settings = $.extend({ ajaxIdentifier: da.action && da.action.ajaxIdentifier }, settings);

    waitForGrid(regionId, (region) => {
      if (region.element.data("igsf")) return;
      region.element.data("igsf", new SmartFilter(region, settings));
    });
  };
})(apex, apex.jQuery);
