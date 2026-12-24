"
I read texts in Markdown, as CommonMark defines it, with the tables, footnotes, tasks and crossed words that many sites add. I am written in Rust, with the library pulldown-cmark.

Example:

	WasmMarkdown new download.
	WasmMarkdown new htmlOf: '# Hello'. ""'<h1>Hello</h1>
'""
	WasmMarkdown new headingsOf: '# Hello
## World'. ""{ 1 -> 'Hello'. 2 -> 'World' }""
	WasmMarkdown new linksOf: 'See [Pharo](https://pharo.org).' ""{ 'Pharo' -> 'https://pharo.org' }""

HTML inside of the text is kept as it is. So clean what I answer before a page shows a text of somebody that you do not trust.

Origin: https://github.com/pulldown-cmark/pulldown-cmark. Licence: MIT.
"
Class {
	#name : 'WasmMarkdown',
	#superclass : 'WasmPublishedComponent',
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'accessing' }
WasmMarkdown >> checksum [

	^ '20d18f3072689fbdc941671330181ffd667de214a1e69cd98eee9b3bb7ca5e4e'
]

{ #category : 'reading' }
WasmMarkdown >> documentOf: aString [
	"The WasmResource of the text. The component keeps the text while the resource is open."

	^ (self newInstance at: 'pharo-wasmtime:markdown/documents' at: 'document')
		  value: aString
		  value: #( #tables #footnotes #strikethrough #'task-lists' )
]

{ #category : 'reading' }
WasmMarkdown >> headingsOf: aString [
	"The headings in their order: for each one, its level and its words."

	^ ((self documentOf: aString) at: 'headings') value collect: [ :each | (each at: #level) -> (each at: #text) ]
]

{ #category : 'reading' }
WasmMarkdown >> htmlOf: aString [
	"The text as HTML, without the head and the body of a page."

	^ (self newInstance at: 'render') value: aString
]

{ #category : 'reading' }
WasmMarkdown >> linksOf: aString [
	"The links in their order: for each one, its words and its address."

	^ ((self documentOf: aString) at: 'links') value collect: [ :each | (each at: #text) -> (each at: #target) ]
]

{ #category : 'accessing' }
WasmMarkdown >> name [

	^ 'markdown'
]

{ #category : 'accessing' }
WasmMarkdown >> version [

	^ '1.0.0'
]
