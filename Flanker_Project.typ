// Some definitions presupposed by pandoc's typst output.
#let blockquote(body) = [
  #set text( size: 0.92em )
  #block(inset: (left: 1.5em, top: 0.2em, bottom: 0.2em))[#body]
]

#let horizontalrule = [
  #line(start: (25%,0%), end: (75%,0%))
]

#let endnote(num, contents) = [
  #stack(dir: ltr, spacing: 3pt, super[#num], contents)
]

#show terms: it => {
  it.children
    .map(child => [
      #strong[#child.term]
      #block(inset: (left: 1.5em, top: -0.4em))[#child.description]
      ])
    .join()
}

// Some quarto-specific definitions.

#show raw.where(block: true): set block(
    fill: luma(230),
    width: 100%,
    inset: 8pt,
    radius: 2pt
  )

#let block_with_new_content(old_block, new_content) = {
  let d = (:)
  let fields = old_block.fields()
  fields.remove("body")
  if fields.at("below", default: none) != none {
    // TODO: this is a hack because below is a "synthesized element"
    // according to the experts in the typst discord...
    fields.below = fields.below.amount
  }
  return block.with(..fields)(new_content)
}

#let empty(v) = {
  if type(v) == "string" {
    // two dollar signs here because we're technically inside
    // a Pandoc template :grimace:
    v.matches(regex("^\\s*$")).at(0, default: none) != none
  } else if type(v) == "content" {
    if v.at("text", default: none) != none {
      return empty(v.text)
    }
    for child in v.at("children", default: ()) {
      if not empty(child) {
        return false
      }
    }
    return true
  }

}

// Subfloats
// This is a technique that we adapted from https://github.com/tingerrr/subpar/
#let quartosubfloatcounter = counter("quartosubfloatcounter")

#let quarto_super(
  kind: str,
  caption: none,
  label: none,
  supplement: str,
  position: none,
  subrefnumbering: "1a",
  subcapnumbering: "(a)",
  body,
) = {
  context {
    let figcounter = counter(figure.where(kind: kind))
    let n-super = figcounter.get().first() + 1
    set figure.caption(position: position)
    [#figure(
      kind: kind,
      supplement: supplement,
      caption: caption,
      {
        show figure.where(kind: kind): set figure(numbering: _ => numbering(subrefnumbering, n-super, quartosubfloatcounter.get().first() + 1))
        show figure.where(kind: kind): set figure.caption(position: position)

        show figure: it => {
          let num = numbering(subcapnumbering, n-super, quartosubfloatcounter.get().first() + 1)
          show figure.caption: it => {
            num.slice(2) // I don't understand why the numbering contains output that it really shouldn't, but this fixes it shrug?
            [ ]
            it.body
          }

          quartosubfloatcounter.step()
          it
          counter(figure.where(kind: it.kind)).update(n => n - 1)
        }

        quartosubfloatcounter.update(0)
        body
      }
    )#label]
  }
}

// callout rendering
// this is a figure show rule because callouts are crossreferenceable
#show figure: it => {
  if type(it.kind) != "string" {
    return it
  }
  let kind_match = it.kind.matches(regex("^quarto-callout-(.*)")).at(0, default: none)
  if kind_match == none {
    return it
  }
  let kind = kind_match.captures.at(0, default: "other")
  kind = upper(kind.first()) + kind.slice(1)
  // now we pull apart the callout and reassemble it with the crossref name and counter

  // when we cleanup pandoc's emitted code to avoid spaces this will have to change
  let old_callout = it.body.children.at(1).body.children.at(1)
  let old_title_block = old_callout.body.children.at(0)
  let old_title = old_title_block.body.body.children.at(2)

  // TODO use custom separator if available
  let new_title = if empty(old_title) {
    [#kind #it.counter.display()]
  } else {
    [#kind #it.counter.display(): #old_title]
  }

  let new_title_block = block_with_new_content(
    old_title_block, 
    block_with_new_content(
      old_title_block.body, 
      old_title_block.body.body.children.at(0) +
      old_title_block.body.body.children.at(1) +
      new_title))

  block_with_new_content(old_callout,
    block(below: 0pt, new_title_block) +
    old_callout.body.children.at(1))
}

// 2023-10-09: #fa-icon("fa-info") is not working, so we'll eval "#fa-info()" instead
#let callout(body: [], title: "Callout", background_color: rgb("#dddddd"), icon: none, icon_color: black) = {
  block(
    breakable: false, 
    fill: background_color, 
    stroke: (paint: icon_color, thickness: 0.5pt, cap: "round"), 
    width: 100%, 
    radius: 2pt,
    block(
      inset: 1pt,
      width: 100%, 
      below: 0pt, 
      block(
        fill: background_color, 
        width: 100%, 
        inset: 8pt)[#text(icon_color, weight: 900)[#icon] #title]) +
      if(body != []){
        block(
          inset: 1pt, 
          width: 100%, 
          block(fill: white, width: 100%, inset: 8pt, body))
      }
    )
}

//#assert(sys.version.at(1) >= 11 or sys.version.at(0) > 0, message: "This template requires Typst Version 0.11.0 or higher. The version of Quarto you are using uses Typst version is " + str(sys.version.at(0)) + "." + str(sys.version.at(1)) + "." + str(sys.version.at(2)) + ". You will need to upgrade to Quarto 1.5 or higher to use apaquarto-typst.")

// counts how many appendixes there are
#let appendixcounter = counter("appendix")
// make latex logo
// https://github.com/typst/typst/discussions/1732#discussioncomment-11286036
#let TeX = {
  set text(font: "New Computer Modern",)
  let t = "T"
  let e = text(baseline: 0.22em, "E")
  let x = "X"
  box(t + h(-0.14em) + e + h(-0.14em) + x)
}

#let LaTeX = {
  set text(font: "New Computer Modern")
  let l = "L"
  let a = text(baseline: -0.35em, size: 0.66em, "A")
  box(l + h(-0.32em) + a + h(-0.13em) + TeX)
}

#let firstlineindent=0.5in

// documentmode: man
#let man(
  title: none,
  runninghead: none,
  margin: (x: 1in, y: 1in),
  paper: "us-letter",
  font: ("Times", "Times New Roman"),
  fontsize: 12pt,
  leading: 18pt,
  spacing: 18pt,
  firstlineindent: 0.5in,
  toc: false,
  lang: "en",
  cols: 1,
  numbersections: false,
  numberdepth: 3,
  first-page: 1,
  suppresstitlepage: false,
  doc,
) = {

  if suppresstitlepage {counter(page).update(first-page)}

  set page(
    margin: margin,
    paper: paper,
    header-ascent: 50%,
    header: grid(
      columns: (9fr, 1fr),
      align(left)[#upper[#runninghead]],
      align(right)[#context counter(page).display()]
    )
  )
  

  

 

  set table(    
    stroke: (x, y) => (
        top: if y <= 1 { 0.5pt } else { 0pt },
        bottom: .5pt,
      )
  )

  set par(
    justify: false, 
    leading: leading,
    first-line-indent: firstlineindent
  )

  // Also "leading" space between paragraphs
  set block(spacing: spacing, above: spacing, below: spacing)

  set text(
    font: font,
    size: fontsize,
    lang: lang
  )
  
  show link: set text(blue)
  show "al.'s": "al.\u{2019}s"

  show quote: set pad(x: 0.5in)
  show quote: set par(leading: leading)
  show quote: set block(spacing: spacing, above: spacing, below: spacing)
  // show LaTeX
  show "TeX": TeX
  show "LaTeX": LaTeX

  // format figure captions
  show figure.where(kind: "quarto-float-fig"): it => block(width: 100%, breakable: false)[
    #if int(appendixcounter.display().at(0)) > 0 [
      #heading(level: 2, outlined: false)[#it.supplement #appendixcounter.display("A")#it.counter.display()]
    ] else [
      #heading(level: 2, outlined: false)[#it.supplement #it.counter.display()]
    ]
    #align(left)[#par[#emph[#it.caption.body]]]
    #align(center)[#it.body]
  ]
  
  // format table captions
  show figure.where(kind: "quarto-float-tbl"): it => block(width: 100%, breakable: false)[#align(left)[
  
    #if int(appendixcounter.display().at(0)) > 0 [
      #heading(level: 2, outlined: false, numbering: none)[#it.supplement #appendixcounter.display("A")#it.counter.display()]
    ] else [
      #heading(level: 2, outlined: false, numbering: none)[#it.supplement #it.counter.display()]
    ]
    #par[#emph[#it.caption.body]]
    #block[#it.body]
  ]]
  
    set heading(numbering: "1.1")
    
    show heading: set text(size: fontsize)


 // Redefine headings up to level 5 
  show heading.where(
    level: 1
  ): it => block(width: 100%, below: leading, above: leading)[
    #set align(center)
    #if(numbersections and it.outlined and numberdepth > 0 and counter(heading).get().at(0) > 0) [#counter(heading).display()] #it.body
  ]
  
  show heading.where(
    level: 2
  ): it => block(width: 100%, below: leading, above: leading)[
    #set align(left)
    #if(numbersections and it.outlined and numberdepth > 1 and counter(heading).get().at(0) > 0) [#counter(heading).display()] #it.body
  ]
  
  show heading.where(
    level: 3
  ): it => block(width: 100%, below: leading, above: leading)[
    #set align(left)
    #set text(style: "italic")
    #if(numbersections and it.outlined and numberdepth > 2 and counter(heading).get().at(0) > 0) [#counter(heading).display()] #it.body
  ]

  show heading.where(
    level: 4
  ): it => text(
    weight: "bold",
    it.body
  )

  show heading.where(
    level: 5
  ): it => text(
    weight: "bold",
    style: "italic",
    it.body
  )
  
  

  if cols == 1 {
    doc
  } else {
    columns(cols, gutter: 4%, doc)
  }
  



}


#show: document => man(
  runninghead: "STABILITY EFFECTS IN AGING",
  font: ("Arial",),
  numberdepth: 3,
  document,
)

\
\
#block[
#heading(
level: 
1
, 
numbering: 
none
, 
outlined: 
false
, 
[
Stability effects in difference scores: different meanings with younger and older adults
]
)
]
#set align(center)
#block[
\
John A. E. Anderson

Department of Cognitive Science, Carleton University

]
#set align(left)
\
\
#block[
#heading(
level: 
1
, 
numbering: 
none
, 
outlined: 
false
, 
[
Author Note
]
)
]
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
John A. E. Anderson #box(image("_extensions/wjschne/apaquarto/ORCID-iD_icon-vector.svg", width: 4.23mm)) #link("https://orcid.org/0000-0001-6511-1957")

Correspondence concerning this article should be addressed to John A. E. Anderson, Department of Cognitive Science, Carleton University, 1234 Capital St., New York, NY 12084-1234, USA, Email: #link("mailto:johnanderson3@cunet.carleton.ca")[johnanderson3\@cunet.carleton.ca]

#pagebreak()

#block[
#heading(
level: 
1
, 
numbering: 
none
, 
outlined: 
false
, 
[
Abstract
]
)
]
#block[
This document is a template.

]
#block[
#heading(
level: 
1
, 
numbering: 
none
, 
outlined: 
false
, 
[
Impact Statement
]
)
]
#block[
This template helps you get started.

]
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
#emph[Keywords];: bilingualism, hierarchical models, difference scores, stability

#pagebreak()

#block[
#heading(
level: 
1
, 
numbering: 
none
, 
outlined: 
false
, 
[
Stability effects in difference scores: different meanings with younger and older adults
]
)
]
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
This is my first paragraph. Any section headings in the introduction should be in levels 2–5.

== Section in Introduction
<section-in-introduction>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

Integer molestie pretium sapien eu pretium. Sed mollis porta est, a consectetur diam iaculis vitae. Maecenas eu nisl sed ligula ultrices molestie sed quis nibh. Duis in porta risus. Sed a lacus eget augue condimentum tempor. Sed lacinia quam sagittis risus sodales volutpat. Integer non vestibulum ligula, eu ultricies erat. Vestibulum in laoreet nunc. Etiam efficitur eros nec nulla gravida, vel porta nisi congue. Mauris lacus erat, vestibulum tincidunt sapien sed, varius tristique massa. Class aptent taciti sociosqu ad litora torquent per conubia nostra, per inceptos himenaeos. Aenean eget vulputate tortor, ut dapibus felis. Nunc vel felis venenatis, egestas ex ac, ornare quam. Quisque gravida, metus sed cursus semper, lectus turpis sagittis est, vel congue magna ipsum at est. Vestibulum convallis, dolor vel mollis facilisis, nulla orci vestibulum nisl, ac aliquet ex velit non massa. Proin id auctor nisl.

In et sapien a lectus blandit dignissim. Aliquam accumsan, sapien et hendrerit volutpat, erat nulla euismod sem, ut feugiat erat ex vitae nibh. Etiam molestie rutrum erat nec hendrerit. Quisque tristique bibendum tristique. Cras ac scelerisque velit, et blandit sem. Vestibulum in risus eros. Maecenas dapibus aliquam urna, eget accumsan arcu pharetra ut. Donec pharetra convallis turpis, non ullamcorper quam.

Nullam ornare interdum enim quis finibus. Nunc ut euismod tellus. Nunc rutrum ultrices dignissim. Donec feugiat lorem vitae consequat dictum. Nullam egestas semper dapibus. Mauris tempus libero sit amet tristique dapibus. Sed pulvinar euismod nisi ac efficitur. Ut lobortis fringilla vestibulum. Vivamus dictum mauris id leo rhoncus viverra. Nunc efficitur sem eu lectus viverra euismod. Vestibulum ante ipsum primis in faucibus orci luctus et ultrices posuere cubilia curae; Cras eros arcu, imperdiet sit amet lobortis sit amet, aliquet vitae velit.

Aenean tempor diam vitae lectus vehicula eleifend. Aliquam posuere ac tortor eget suscipit. Nulla finibus tempus ipsum ac cursus. Etiam quis vestibulum leo. Sed mattis diam at lacus consectetur dignissim vitae at urna. Suspendisse vel lacus orci. Integer eleifend elementum velit. Nullam faucibus ornare nunc et dignissim. Aliquam iaculis mi ut neque pharetra varius.

This is a reference Burgoyne et al. (#link(<ref-burgoyneNatureMeasurementAttention2023>)[2023];). And here is another reference Draheim et al. (#link(<ref-draheimRoleAttentionControl2022>)[2022];).

= Method
<method>
== Participants
<participants>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

In et sapien a lectus blandit dignissim. Aliquam accumsan, sapien et hendrerit volutpat, erat nulla euismod sem, ut feugiat erat ex vitae nibh. Etiam molestie rutrum erat nec hendrerit. Quisque tristique bibendum tristique. Cras ac scelerisque velit, et blandit sem. Vestibulum in risus eros. Maecenas dapibus aliquam urna, eget accumsan arcu pharetra ut. Donec pharetra convallis turpis, non ullamcorper quam.

== Measures
<measures>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

Aenean tempor diam vitae lectus vehicula eleifend. Aliquam posuere ac tortor eget suscipit. Nulla finibus tempus ipsum ac cursus. Etiam quis vestibulum leo. Sed mattis diam at lacus consectetur dignissim vitae at urna. Suspendisse vel lacus orci. Integer eleifend elementum velit. Nullam faucibus ornare nunc et dignissim. Aliquam iaculis mi ut neque pharetra varius.

== Procedure
<procedure>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

Integer molestie pretium sapien eu pretium. Sed mollis porta est, a consectetur diam iaculis vitae. Maecenas eu nisl sed ligula ultrices molestie sed quis nibh. Duis in porta risus. Sed a lacus eget augue condimentum tempor. Sed lacinia quam sagittis risus sodales volutpat. Integer non vestibulum ligula, eu ultricies erat. Vestibulum in laoreet nunc. Etiam efficitur eros nec nulla gravida, vel porta nisi congue. Mauris lacus erat, vestibulum tincidunt sapien sed, varius tristique massa. Class aptent taciti sociosqu ad litora torquent per conubia nostra, per inceptos himenaeos. Aenean eget vulputate tortor, ut dapibus felis. Nunc vel felis venenatis, egestas ex ac, ornare quam. Quisque gravida, metus sed cursus semper, lectus turpis sagittis est, vel congue magna ipsum at est. Vestibulum convallis, dolor vel mollis facilisis, nulla orci vestibulum nisl, ac aliquet ex velit non massa. Proin id auctor nisl.

In et sapien a lectus blandit dignissim. Aliquam accumsan, sapien et hendrerit volutpat, erat nulla euismod sem, ut feugiat erat ex vitae nibh. Etiam molestie rutrum erat nec hendrerit. Quisque tristique bibendum tristique. Cras ac scelerisque velit, et blandit sem. Vestibulum in risus eros. Maecenas dapibus aliquam urna, eget accumsan arcu pharetra ut. Donec pharetra convallis turpis, non ullamcorper quam.

= Results
<results>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

Integer molestie pretium sapien eu pretium. Sed mollis porta est, a consectetur diam iaculis vitae. Maecenas eu nisl sed ligula ultrices molestie sed quis nibh. Duis in porta risus. Sed a lacus eget augue condimentum tempor. Sed lacinia quam sagittis risus sodales volutpat. Integer non vestibulum ligula, eu ultricies erat. Vestibulum in laoreet nunc. Etiam efficitur eros nec nulla gravida, vel porta nisi congue. Mauris lacus erat, vestibulum tincidunt sapien sed, varius tristique massa. Class aptent taciti sociosqu ad litora torquent per conubia nostra, per inceptos himenaeos. Aenean eget vulputate tortor, ut dapibus felis. Nunc vel felis venenatis, egestas ex ac, ornare quam. Quisque gravida, metus sed cursus semper, lectus turpis sagittis est, vel congue magna ipsum at est. Vestibulum convallis, dolor vel mollis facilisis, nulla orci vestibulum nisl, ac aliquet ex velit non massa. Proin id auctor nisl.

In et sapien a lectus blandit dignissim. Aliquam accumsan, sapien et hendrerit volutpat, erat nulla euismod sem, ut feugiat erat ex vitae nibh. Etiam molestie rutrum erat nec hendrerit. Quisque tristique bibendum tristique. Cras ac scelerisque velit, et blandit sem. Vestibulum in risus eros. Maecenas dapibus aliquam urna, eget accumsan arcu pharetra ut. Donec pharetra convallis turpis, non ullamcorper quam.

Nullam ornare interdum enim quis finibus. Nunc ut euismod tellus. Nunc rutrum ultrices dignissim. Donec feugiat lorem vitae consequat dictum. Nullam egestas semper dapibus. Mauris tempus libero sit amet tristique dapibus. Sed pulvinar euismod nisi ac efficitur. Ut lobortis fringilla vestibulum. Vivamus dictum mauris id leo rhoncus viverra. Nunc efficitur sem eu lectus viverra euismod. Vestibulum ante ipsum primis in faucibus orci luctus et ultrices posuere cubilia curae; Cras eros arcu, imperdiet sit amet lobortis sit amet, aliquet vitae velit.

Aenean tempor diam vitae lectus vehicula eleifend. Aliquam posuere ac tortor eget suscipit. Nulla finibus tempus ipsum ac cursus. Etiam quis vestibulum leo. Sed mattis diam at lacus consectetur dignissim vitae at urna. Suspendisse vel lacus orci. Integer eleifend elementum velit. Nullam faucibus ornare nunc et dignissim. Aliquam iaculis mi ut neque pharetra varius.

= Discussion
<discussion>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

Integer molestie pretium sapien eu pretium. Sed mollis porta est, a consectetur diam iaculis vitae. Maecenas eu nisl sed ligula ultrices molestie sed quis nibh. Duis in porta risus. Sed a lacus eget augue condimentum tempor. Sed lacinia quam sagittis risus sodales volutpat. Integer non vestibulum ligula, eu ultricies erat. Vestibulum in laoreet nunc. Etiam efficitur eros nec nulla gravida, vel porta nisi congue. Mauris lacus erat, vestibulum tincidunt sapien sed, varius tristique massa. Class aptent taciti sociosqu ad litora torquent per conubia nostra, per inceptos himenaeos. Aenean eget vulputate tortor, ut dapibus felis. Nunc vel felis venenatis, egestas ex ac, ornare quam. Quisque gravida, metus sed cursus semper, lectus turpis sagittis est, vel congue magna ipsum at est. Vestibulum convallis, dolor vel mollis facilisis, nulla orci vestibulum nisl, ac aliquet ex velit non massa. Proin id auctor nisl.

In et sapien a lectus blandit dignissim. Aliquam accumsan, sapien et hendrerit volutpat, erat nulla euismod sem, ut feugiat erat ex vitae nibh. Etiam molestie rutrum erat nec hendrerit. Quisque tristique bibendum tristique. Cras ac scelerisque velit, et blandit sem. Vestibulum in risus eros. Maecenas dapibus aliquam urna, eget accumsan arcu pharetra ut. Donec pharetra convallis turpis, non ullamcorper quam.

Nullam ornare interdum enim quis finibus. Nunc ut euismod tellus. Nunc rutrum ultrices dignissim. Donec feugiat lorem vitae consequat dictum. Nullam egestas semper dapibus. Mauris tempus libero sit amet tristique dapibus. Sed pulvinar euismod nisi ac efficitur. Ut lobortis fringilla vestibulum. Vivamus dictum mauris id leo rhoncus viverra. Nunc efficitur sem eu lectus viverra euismod. Vestibulum ante ipsum primis in faucibus orci luctus et ultrices posuere cubilia curae; Cras eros arcu, imperdiet sit amet lobortis sit amet, aliquet vitae velit.

Aenean tempor diam vitae lectus vehicula eleifend. Aliquam posuere ac tortor eget suscipit. Nulla finibus tempus ipsum ac cursus. Etiam quis vestibulum leo. Sed mattis diam at lacus consectetur dignissim vitae at urna. Suspendisse vel lacus orci. Integer eleifend elementum velit. Nullam faucibus ornare nunc et dignissim. Aliquam iaculis mi ut neque pharetra varius.

== Limitations and Future Directions
<limitations-and-future-directions>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

== Conclusion
<conclusion>
#par()[#text(size:0.5em)[#h(0.0em)]]
#v(-18pt)
Lorem ipsum dolor sit amet, consectetur adipiscing elit. Suspendisse ornare magna a odio molestie auctor. Nunc cursus felis in est consectetur laoreet. Morbi pulvinar felis sit amet elit iaculis, vulputate pellentesque lectus placerat. Mauris lobortis laoreet nibh et efficitur. Pellentesque habitant morbi tristique senectus et netus et malesuada fames ac turpis egestas. Pellentesque eu velit faucibus, vestibulum lectus at, iaculis ipsum. Quisque ac laoreet arcu. Fusce vitae venenatis libero. Aliquam imperdiet eget nulla sit amet blandit.

= References
<references>
#set par(first-line-indent: 0in, hanging-indent: 0.5in)
#block[
#block[
Burgoyne, A. P., Tsukahara, J. S., Mashburn, C. A., Pak, R., & Engle, R. W. (2023). Nature and measurement of attention control. #emph[Journal of Experimental Psychology: General];, #emph[152];(8), 2369–2402. #link("https://doi.org/10.1037/xge0001408")

] <ref-burgoyneNatureMeasurementAttention2023>
#block[
Draheim, C., Pak, R., Draheim, A. A., & Engle, R. W. (2022). The role of attention control in complex real-world tasks. #emph[Psychonomic Bulletin & Review];, #emph[29];(4), 1143–1197. #link("https://doi.org/10.3758/s13423-021-02052-2")

] <ref-draheimRoleAttentionControl2022>
] <refs>
#set par(first-line-indent: 0.5in, hanging-indent: 0in)
#pagebreak(weak: true)
= Appendix A
#counter(figure.where(kind: "quarto-float-fig")).update(0)
#counter(figure.where(kind: "quarto-float-tbl")).update(0)
#appendixcounter.step()
= This Section Is an Appendix
<apx-a>
#pagebreak(weak: true)
= Appendix B
#counter(figure.where(kind: "quarto-float-fig")).update(0)
#counter(figure.where(kind: "quarto-float-tbl")).update(0)
#appendixcounter.step()
= Another Appendix
<apx-b>


 
  
#set bibliography(style: "\_extensions/wjschne/apaquarto/apa.csl") 


