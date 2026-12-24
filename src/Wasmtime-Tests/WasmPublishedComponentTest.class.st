"
I test the components of this project that the package Wasmtime-Examples uses. They come from the checkout of the repository. So I also see whether the SHA-256 in the code is that of the file.

Example:

	WasmPublishedComponentTest run: #testHtml
"
Class {
	#name : 'WasmPublishedComponentTest',
	#superclass : 'WasmTestCase',
	#category : 'Wasmtime-Tests-Examples',
	#package : 'Wasmtime-Tests',
	#tag : 'Examples'
}

{ #category : 'support' }
WasmPublishedComponentTest >> rowsOf: aForm at: aPoint [

	^ (0 to: 6) collect: [ :y |
			  (0 to: 6)
				  collect: [ :x |
						  (aForm pixelValueAt: aPoint + (x @ y)) = 1
							  ifTrue: [ $# ]
							  ifFalse: [ $. ] ]
				  as: String ]
]

{ #category : 'tests - qr code' }
WasmPublishedComponentTest >> testCorrection [
	"More correction needs more space."

	| code text |
	code := self needComponentOf: WasmQRCode.
	text := String new: 100 withAll: $a.
	self assert: (code
			 correction: #high;
			 formOf: text) width > (code
			 correction: #low;
			 formOf: text) width.
	self
		should: [
				code
					correction: #none;
					formOf: text ]
		raise: WasmValueError
]

{ #category : 'tests - markdown' }
WasmPublishedComponentTest >> testDocument [
	"The resource can be asked several times, until it is closed."

	| document link |
	document := (self needComponentOf: WasmMarkdown) documentOf: '[a](b "c")'.
	self assert: (document at: 'html') value equals: '<p><a href="b" title="c">a</a></p>' , String lf.
	link := (document at: 'links') value first.
	self assert: (link at: #title) equals: 'c'.
	document close.
	self should: [ (document at: 'links') value ] raise: WasmValueError
]

{ #category : 'tests - qr code' }
WasmPublishedComponentTest >> testForm [
	"The corners show whether each square is at its place: a large square in three of them."

	| form |
	form := (self needComponentOf: WasmQRCode)
		        scale: 1;
		        formOf: 'pharo'.
	self assert: form extent equals: 29 @ 29.
	self assert: form depth equals: 1.
	{
		(4 @ 4).
		(18 @ 4).
		(4 @ 18) } do: [ :corner |
		self assert: (self rowsOf: form at: corner) equals: #( '#######' '#.....#' '#.###.#' '#.###.#' '#.###.#' '#.....#' '#######' ) ].
	self deny: (self rowsOf: form at: 18 @ 18) equals: (self rowsOf: form at: 4 @ 4).
	0 to: 28 do: [ :index | self assert: (form pixelValueAt: index @ 3) isZero ]
]

{ #category : 'tests - markdown' }
WasmPublishedComponentTest >> testHeadings [

	self
		assert: ((self needComponentOf: WasmMarkdown) headingsOf: '# One *two* `three`

text

### Four')
		equals: {
				(1 -> 'One two three').
				(3 -> 'Four') }
]

{ #category : 'tests - markdown' }
WasmPublishedComponentTest >> testHtml [

	| markdown |
	markdown := self needComponentOf: WasmMarkdown.
	self assert: (markdown htmlOf: '') equals: ''.
	self assert: (markdown htmlOf: '# ' , self wideText) trimRight equals: ('<h1>{1}</h1>' format: { self wideText }).
	self assert: (markdown htmlOf: '~~old~~') trimRight equals: '<p><del>old</del></p>'.
	self assert: ((markdown htmlOf: '| a |
| - |
| b |' withUnixLineEndings) includesSubstring: '<td>b</td>')
]

{ #category : 'tests' }
WasmPublishedComponentTest >> testInstallMakesTheFolder [

	| published source folder |
	source := (self needComponentOf: WasmMarkdown) file.
	folder := FileLocator temp asFileReference / ('wasmtime-install-' , UUID new asString36).
	published := WasmMarkdown new
		             directory: folder / 'modules';
		             yourself.
	[
		published install: source.
		self assert: published file binaryReadStream upToEnd equals: source binaryReadStream upToEnd ] ensure: [ folder ensureDeleteAll ]
]

{ #category : 'tests - markdown' }
WasmPublishedComponentTest >> testLargeText [

	| text html |
	text := String streamContents: [ :stream | 1 to: 20000 do: [ :index | stream << '- line ' << index asString << String lf ] ].
	html := (self needComponentOf: WasmMarkdown) htmlOf: text.
	self assert: (html includesSubstring: '<li>line 20000</li>').
	self assert: html lines size equals: 20002
]

{ #category : 'tests - markdown' }
WasmPublishedComponentTest >> testLinks [

	self
		assert: ((self needComponentOf: WasmMarkdown) linksOf: '[a](b) and [**c**][d]

[d]: e "f"')
		equals: {
				('a' -> 'b').
				('c' -> 'e') }
]

{ #category : 'tests' }
WasmPublishedComponentTest >> testNothingIsAskedFor [
	"They get nothing of the system."

	WasmPublishedComponent subclasses do: [ :each | self assertEmpty: (self needComponentOf: each) module imports ]
]

{ #category : 'tests - qr code' }
WasmPublishedComponentTest >> testScale [

	| small large |
	small := (self needComponentOf: WasmQRCode)
		         scale: 1;
		         formOf: 'pharo'.
	large := WasmQRCode new
		         scale: 3;
		         formOf: 'pharo'.
	self assert: large extent equals: small extent * 3.
	0 to: 28 do: [ :x |
			0 to: 28 do: [ :y |
					self assert: (large pixelValueAt: x @ y * 3) equals: (small pixelValueAt: x @ y).
					self assert: (large pixelValueAt: x @ y * 3 + 2) equals: (small pixelValueAt: x @ y) ] ]
]

{ #category : 'tests - qr code' }
WasmPublishedComponentTest >> testTextTooLong [

	| code |
	code := self needComponentOf: WasmQRCode.
	self
		should: [ code formOf: (String new: 3000 withAll: $a) ]
		raise: WasmResultError
		withExceptionDo: [ :error | self assert: error value equals: #'text-too-long' -> 3000 ].
	self
		should: [ code formOf: 'a' , Character null asString ]
		raise: WasmResultError
		withExceptionDo: [ :error | self assert: error value equals: #'text-with-zero' ]
]
