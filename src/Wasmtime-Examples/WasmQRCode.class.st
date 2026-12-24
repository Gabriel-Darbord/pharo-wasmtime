"
I draw a QR code for a text, for example an address that a telephone reads from the screen. I am written in C, with the library qrcodegen of Project Nayuki.

Example:

	WasmQRCode new download.
	WasmQRCode new formOf: 'https://pharo.org'

A text that is too long for a QR code signals a WasmResultError. The largest one holds about 2900 bytes, and less with more correction.

Origin: https://github.com/nayuki/QR-Code-generator. Licence: MIT.

Instance variables:
- correction: how much of the image can be lost: #low, #medium, #quartile or #high
- scale: how many pixels a small square is wide
"
Class {
	#name : 'WasmQRCode',
	#superclass : 'WasmPublishedComponent',
	#instVars : [
		'correction',
		'scale'
	],
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'accessing' }
WasmQRCode >> checksum [

	^ '22e5942f3cbeda2b63b082d905b034dce558813800dc5919121668312a09c2c7'
]

{ #category : 'accessing' }
WasmQRCode >> correction: aSymbol [
	"How much of the image can be lost: #low is about 7 percent, #medium 15, #quartile 25 and #high 30."

	correction := aSymbol
]

{ #category : 'drawing' }
WasmQRCode >> formOf: aString [
	"The image in black and white. Around it is the white border of four squares that a camera needs."

	| image size border form |
	image := (self newInstance at: 'encode') value: aString value: correction.
	size := image at: #size.
	border := 4.
	form := Form extent: (2 * border + size) asPoint * scale depth: 1.
	(image at: #modules) withIndexDo: [ :isDark :index |
			isDark ifTrue: [
					| column row |
					column := index - 1 \\ size.
					row := index - 1 // size.
					form fillBlack: (column @ row + border * scale extent: scale asPoint) ] ].
	^ form
]

{ #category : 'initialization' }
WasmQRCode >> initialize [

	super initialize.
	correction := #medium.
	scale := 8
]

{ #category : 'accessing' }
WasmQRCode >> name [

	^ 'qr-code'
]

{ #category : 'accessing' }
WasmQRCode >> scale: aNumber [

	scale := aNumber
]

{ #category : 'accessing' }
WasmQRCode >> version [

	^ '1.0.0'
]
