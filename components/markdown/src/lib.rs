//! The component `markdown.wasm`: pulldown-cmark behind the interface in `wit/markdown.wit`.

use exports::pharo_wasmtime::markdown::documents::{
    Extensions, Guest as Documents, GuestDocument, Heading, Link,
};
use pulldown_cmark::{Event, Options, Parser, Tag, TagEnd, html};

wit_bindgen::generate!({ world: "markdown" });

struct Markdown;

struct Document {
    text: String,
    options: Options,
}

impl Document {
    fn events(&self) -> Parser<'_> {
        Parser::new_ext(&self.text, self.options)
    }

    fn to_html(&self) -> String {
        let mut page = String::with_capacity(self.text.len() * 2);
        html::push_html(&mut page, self.events());
        page
    }
}

/// The words of a heading or a link, without what marks them.
fn add_words(text: &mut String, event: &Event) {
    match event {
        Event::Text(words) | Event::Code(words) => text.push_str(words),
        Event::SoftBreak | Event::HardBreak => text.push(' '),
        _ => {}
    }
}

fn options_for(extensions: Extensions) -> Options {
    let all = [
        (Extensions::TABLES, Options::ENABLE_TABLES),
        (Extensions::FOOTNOTES, Options::ENABLE_FOOTNOTES),
        (Extensions::STRIKETHROUGH, Options::ENABLE_STRIKETHROUGH),
        (Extensions::TASK_LISTS, Options::ENABLE_TASKLISTS),
        (Extensions::SMART_PUNCTUATION, Options::ENABLE_SMART_PUNCTUATION),
    ];
    all.into_iter()
        .filter(|(extension, _)| extensions.contains(*extension))
        .map(|(_, option)| option)
        .collect()
}

impl Guest for Markdown {
    fn render(text: String) -> String {
        let extensions = Extensions::all() - Extensions::SMART_PUNCTUATION;
        Document { text, options: options_for(extensions) }.to_html()
    }
}

impl Documents for Markdown {
    type Document = Document;
}

impl GuestDocument for Document {
    fn new(text: String, extensions: Extensions) -> Self {
        Document { text, options: options_for(extensions) }
    }

    fn html(&self) -> String {
        self.to_html()
    }

    fn headings(&self) -> Vec<Heading> {
        let mut headings = Vec::new();
        let mut current: Option<Heading> = None;
        for event in self.events() {
            match event {
                Event::Start(Tag::Heading { level, .. }) => {
                    current = Some(Heading { level: level as u8, text: String::new() });
                }
                Event::End(TagEnd::Heading(_)) => headings.extend(current.take()),
                other => {
                    if let Some(heading) = &mut current {
                        add_words(&mut heading.text, &other);
                    }
                }
            }
        }
        headings
    }

    fn links(&self) -> Vec<Link> {
        let mut links = Vec::new();
        let mut current: Option<Link> = None;
        for event in self.events() {
            match event {
                Event::Start(Tag::Link { dest_url, title, .. }) => {
                    current = Some(Link {
                        target: dest_url.into_string(),
                        title: Some(title.into_string()).filter(|title| !title.is_empty()),
                        text: String::new(),
                    });
                }
                Event::End(TagEnd::Link) => links.extend(current.take()),
                other => {
                    if let Some(link) = &mut current {
                        add_words(&mut link.text, &other);
                    }
                }
            }
        }
        links
    }
}

export!(Markdown);
