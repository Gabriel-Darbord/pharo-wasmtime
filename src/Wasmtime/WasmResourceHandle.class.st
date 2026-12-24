"
I hold what C has for a WasmResource, and I am there when the resource itself was garbage collected.

Then I cannot simply free it. The component wants to drop its resource, which runs its code, and the process of the finalization must not wait for that. So I tell the WasmStoreComponents, and the store closes me before the next call of a component.

Example, as the WasmResource sends it:

	WasmResourceHandle new isLent ""false""

Instance variables:
- instance: the WasmComponentInstance that has the resource
- type: the WasmWitResource
- lendCount: how many calls that are not over use the resource
"
Class {
	#name : 'WasmResourceHandle',
	#superclass : 'WasmHandle',
	#instVars : [
		'instance',
		'type',
		'lendCount'
	],
	#category : 'Wasmtime-Running',
	#package : 'Wasmtime',
	#tag : 'Running'
}

{ #category : 'releasing' }
WasmResourceHandle >> close [
	"Let the component drop its resource, when it can still run. This gives me away as an argument, which releases me."

	self isOpen
		ifTrue: [ instance dropResource: self ]
		ifFalse: [ self release ]
]

{ #category : 'finalization' }
WasmResourceHandle >> finalize [
	"Nobody in Pharo has my resource any more. Its component must run to drop it, and this process cannot wait for that."

	self isOpen
		ifTrue: [ instance store components abandon: self ]
		ifFalse: [ self release ]
]

{ #category : 'initialization' }
WasmResourceHandle >> initialize [

	super initialize.
	lendCount := 0
]

{ #category : 'accessing' }
WasmResourceHandle >> instance [

	^ instance
]

{ #category : 'initialization' }
WasmResourceHandle >> instance: anInstance type: aResource [

	instance := anInstance.
	type := aResource
]

{ #category : 'lending' }
WasmResourceHandle >> isLent [

	^ lendCount > 0
]

{ #category : 'testing' }
WasmResourceHandle >> isOf: aResource in: anInstance [

	^ type == aResource and: [ instance == anInstance ]
]

{ #category : 'testing' }
WasmResourceHandle >> isOpen [
	"When the store is closed or broken, my component is gone."

	^ super isOpen and: [ instance isUsable ]
]

{ #category : 'lending' }
WasmResourceHandle >> lend [

	lendCount := lendCount + 1
]

{ #category : 'lending' }
WasmResourceHandle >> takeBack [

	lendCount := lendCount - 1
]

{ #category : 'accessing' }
WasmResourceHandle >> type [

	^ type
]
