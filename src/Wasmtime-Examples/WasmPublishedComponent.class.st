"
I am a component that this project publishes: its sources and the compiled file are in the folder components/ of the repository. My subclasses make objects of Pharo from what it answers.

I get nothing of the system. Each use has a new instance, with a limit of time and of memory.

Example:

	WasmMarkdown new download.
	WasmMarkdown new htmlOf: 'some *words*'
"
Class {
	#name : 'WasmPublishedComponent',
	#superclass : 'WasmPublishedModule',
	#category : 'Wasmtime-Examples',
	#package : 'Wasmtime-Examples'
}

{ #category : 'testing' }
WasmPublishedComponent class >> isAbstract [

	^ self == WasmPublishedComponent
]

{ #category : 'accessing' }
WasmPublishedComponent >> archiveName [

	^ self name , '.wasm'
]

{ #category : 'private' }
WasmPublishedComponent >> moduleClass [

	^ WasmComponent
]

{ #category : 'running' }
WasmPublishedComponent >> newInstance [

	^ self module instantiateIn: self newStore
]

{ #category : 'accessing' }
WasmPublishedComponent >> url [

	^ 'https://raw.githubusercontent.com/Gabriel-Darbord/pharo-wasmtime/main/components/' , self archiveName
]
