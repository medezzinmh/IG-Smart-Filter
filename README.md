# IG Smart Filter

Filter an Oracle APEX Interactive Grid in plain language, powered by Generative AI. **The AI never writes SQL.**

![Demo](./igsmartfilter.png)

Type *"overdue tasks for Sales, high priority"*: the grid is filtered with its **native** Interactive Grid filters, and one sentence confirms what was understood.

---

## ✨ Features

- Natural-language search bar above any Interactive Grid
- Applies **native IG filters**: visible, editable and removable by the user
- **No SQL generated**: the AI returns a filter list, validated on the server
- Understands relative dates (*last week*, *next 30 days*, *overdue*)
- Works with any Generative AI service configured in APEX (OCI Generative AI, OpenAI, Cohere…)
- Users can type in any language; UI in English or French
- Optional clickable example requests
- One click to clear the AI filters

---

## ⚠️ Requirements

- Oracle APEX **26.2** to import `dynamic_action_plugin_ig_smartfilter.sql` (an APEX export cannot be imported into an older version)
- For APEX 24.1 to 26.1 (the code relies on the `APEX_AI` package), rebuild the plug-in from the sources in [`src/`](./src) (see below)
- A Generative AI service configured in **Workspace Utilities > Generative AI**
- An Interactive Grid region on the page

---

## 🚀 Installation

1. Import `dynamic_action_plugin_ig_smartfilter.sql` into your application
   (**Shared Components > Plug-ins > Import**)
2. Create a Dynamic Action:
   - Event: **Page Load**
   - Action: **IG Smart Filter**
3. Set **Affected Elements** to your Interactive Grid region
4. Optionally set the AI service and a few example requests (see below)

### Older APEX versions (24.1 to 26.1, not tested)

Create the plug-in manually from [`src/`](./src):

| File | Where it goes |
|---|---|
| `ig_smartfilter.pls` | **Source > PL/SQL Code** of a new Dynamic Action plug-in (internal name `IG.SMARTFILTER`) |
| `ig-smartfilter.js` | **Files**, as `ig-smartfilter/js/ig-smartfilter.js`, referenced in **JavaScript > File URLs** |
| `ig-smartfilter.css` | **Files**, as `ig-smartfilter/css/ig-smartfilter.css`, referenced in **CSS > File URLs** |

Then set **Callbacks**: Render `igsf_render`, AJAX `igsf_ajax`; **Standard Attributes**: *For Region*, *Affected Element Required*; and add the 5 custom attributes listed in the Configuration table (static IDs `ai-service`, `language`, `placeholder`, `examples`, `max-filters`).

> Tested on APEX 26.2 only. The manual installation on older versions is provided as is.

---

## ⚙️ Configuration

| Setting | Description | Default |
|---|---|---|
| AI Service Static ID | Static ID of the workspace Generative AI service. Empty = application default service | *(empty)* |
| Language | `Automatic` (application language), `English` or `Français`. Users can still type in any language | Automatic |
| Placeholder | Text displayed in the empty search bar | Language default |
| Example Requests | One request per line, shown as clickable suggestions | *(empty)* |
| Maximum Filters | Maximum number of filters applied for one request | 5 |

---

## 🧠 How It Works

```
 User request ──► AI service ──► JSON filter list ──► Server validation ──► Native IG filters
                  (APEX_AI)      (columns, operators,  (known columns,       (visible and
                                  values)               allowed operators,    removable)
                                                        typed values)
```

1. **Context**: the plug-in describes the grid columns (name, label, type), the values of short-list text columns and today's date.
2. **Structured answer**: the AI is asked for a single JSON object, not prose and not SQL.
3. **Validation**: on the server, every filter is checked: unknown column, operator not allowed for the data type or invalid value → the filter is dropped.
4. **Native filters**: the remaining filters are applied through the standard Interactive Grid filter API, and a short summary is displayed.

### Supported operators

| Data type | Operators |
|---|---|
| Text | equals, not equals, contains, does not contain, starts with, in, not in, is empty, is not empty |
| Number | `=` `≠` `<` `≤` `>` `≥`, between, in, not in, is empty, is not empty |
| Date | `=` `≠` `<` `≤` `>` `≥`, between, last *n* days/weeks/months/years, next *n*…, is empty, is not empty |

---

## 🔒 Security & Privacy

- **No SQL is generated or executed** from the AI answer. Even a manipulated request (*prompt injection*) can only produce filters on existing columns with allowed operators.
- **What is sent to the AI service**: the user request, the column names, labels and types, and today's date. For text columns with **12 distinct values or fewer** among the loaded rows (status, department, priority…), those values are sent as hints so the AI uses the exact spelling. Grid rows themselves are not sent.
- Avoid enabling the plug-in on grids where such short lists of values are sensitive, or choose a provider that meets your data requirements (for example OCI Generative AI in your region).
- **Cost**: each search is one call to your AI service. On a public page, consider a usage limit and a spending cap with your provider.

---

## 📸 Demo

👉 [Live Demo](https://medezzinmh.com/sites/r/byteapex/apex-dev-hub/ig-smart-filter)

📖 Read the story behind it: [Generative AI in Oracle APEX: from demo to production feature](https://medezzinmh.com/sites/r/byteapex/apex-dev-hub/articles)

---

## 🐛 Issues & Support

Use GitHub Issues:
👉 https://github.com/medezzinmh/ig-smart-filter/issues

---

## 📄 License

MIT License

---

## 👤 Author

**Mahmoudi Mohamed Ezzin**  
Oracle APEX Developer
