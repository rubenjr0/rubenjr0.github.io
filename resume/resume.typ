#import "template.typ": dark, dash_line, entry, heading_font, light, muted, primary, template

#show: template
#set document(keywords: ("resume", "AI engineering", "product engineering", "agentic systems", "Rust", "Python", "TypeScript", "backend", "cloud"))

#block(
  width: 100%,
  inset: (x: 0.5in, top: 0.55in, bottom: 0.05in),
)[
  #grid(
    columns: (1fr, auto),
    align: (left + bottom, right + bottom),
    [
      #text(size: 2.1em, weight: "bold", fill: primary, font: heading_font)[Rubén Jiménez Reina] \
      #v(0.2em)
      #text(size: 1.05em, fill: dark, weight: "medium")[AI R&D and Product Engineer]
    ],
    [
      #set text(size: 9.5pt, fill: muted)
      #set align(right)
      Emmendingen (Freiburg), Germany \
      #link("mailto:rubenjr0@proton.me") \
      // #link("tel:+34644430742", "+34 644 43 07 42") \
      #link("https://rubenjr0.eu", "rubenjr0.eu") · #link("https://www.linkedin.com/in/rubenjr0/", "LinkedIn") · #link("https://github.com/rubenjr0/", "GitHub")
    ],
  )
  #v(0.4em)
  #line(length: 100%, stroke: (thickness: 0.12em, paint: primary))
]

#grid(
  columns: (38%, 1fr),
  block(inset: (left: 0.5in, top: 0.3in, bottom: 0.35in))[
    = Skills
    == Programming
    *Rust*, *Python*, TypeScript, SQL, Java

    == AI & ML
    PyTorch, Pydantic AI, multi-vendor LLMs, voice agents (LLM, TTS), eval pipelines (regression, #box[A/B]), Computer Vision

    == Systems & Low-Level
    Compilers, WebAssembly, CUDA, concurrency, Linux

    == Backend & Data
    FastAPI, Axum, REST & RPC, PostgreSQL, Redis, SQLite, event-driven & real-time systems

    == Cloud & Observability
    GCP (Cloud Run, IAM, VPC), Azure, OpenTofu, Terraform, Docker, GitLab CI/CD, OpenTelemetry (Logfire)

    == Security
    E2E cryptography, OAuth / JWT, zero-trust, threat modeling

    #dash_line

    = Languages
    #grid(
      columns: (1fr, auto),
      row-gutter: 0.5em,
      "Spanish", text(fill: muted)[Native],
      "English", text(fill: muted)[Professional],
      "German", text(fill: muted)[Beginner],
    )

    #dash_line

    = Certifications
    #grid(
      columns: 1,
      row-gutter: 0.45em,
      [*NVIDIA DLI* — Deep Learning],
      [*NVIDIA DLI* — CUDA],
    )
  ],
  block(inset: (x: 0.5in, top: 0.3in, bottom: 0.35in))[
    #set list(spacing: 0.8em)
    = Experience
    == Lexic.ai
    #block(above: 0.3em, below: 0.9em)[
      #text(weight: "medium")[AI R&D and Product Engineer] #text(fill: muted, size: 0.9em)[· Oct 2026 – Present] \
      #text(weight: "medium")[Software Developer] #text(fill: muted, size: 0.9em)[· Mar 2026 – Oct 2026]
    ]
    - *Compass (AI auditing platform):* Built from zero to production—started as an internal tool, now a client-facing product. Multi-vendor LLM workflows (Pydantic AI, FastAPI), webhook/email alerts, OpenTofu on GCP & Azure, and Logfire tracing.
    - *Real-time voice agents:* Reduced latency through better LLM and TTS model selection.
    - *Eval pipelines:* Built automated regression and #box[A/B] evals with curated datasets, raising quality and cutting manual testing time.
    - *CI/CD & workflows:* Sped up GitLab CI/CD builds and introduced a shared agent-skill system.

    == Open Source & Projects
    14k+ downloads across personal Rust crates. Contributor to _Burn_ (deep-learning framework); author of _Elk_ (functional language & Rust compiler) and _Veil_ (E2E crypto suite, Rust/WASM).

    == JunctionX Málaga
    #entry("Hackathon · Winner", "Sep 2023")
    Steganography-based traceability system for digital content protection. Advanced to world finals in Finland.

    #dash_line

    = Education
    == BSc Computer Science Engineering
    #entry("Universidad de Málaga, Spain", "2019 – 2025")
    *Outstanding thesis (9.5/10):* ML model estimating depth-map variance for multi-source fusion.

    *Erasmus Exchange (Warsaw, 2023):* Master's-level Computer Vision & Advanced ML (10/10 in both).
  ],
)
