"
I unpack an archive that a test made, whatever its checksum.

	(WasmDownloaderTest selector: #testTheLibraryIsUnpackedWhole) run
"
Class {
	#name : 'WasmUncheckedDownloader',
	#superclass : 'WasmDownloader',
	#category : 'Wasmtime-Tests-Support',
	#package : 'Wasmtime-Tests',
	#tag : 'Support'
}

{ #category : 'private' }
WasmUncheckedDownloader >> check: aFile [
	"Any archive is good."

	
]
