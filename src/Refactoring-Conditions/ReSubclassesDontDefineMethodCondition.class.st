"
I check that no subclass of the given class, direct or indirect, directly defines the given selector.
"
Class {
	#name : 'ReSubclassesDontDefineMethodCondition',
	#superclass : 'ReClassesCondition',
	#instVars : [
		'class',
		'selector'
	],
	#category : 'Refactoring-Conditions',
	#package : 'Refactoring-Conditions'
}

{ #category : 'initialization' }
ReSubclassesDontDefineMethodCondition >> class: aRBClass selector: aSymbol [

	class := aRBClass.
	selector := aSymbol.
	classes := { aRBClass }.
	subjects := classes
]

{ #category : 'displaying' }
ReSubclassesDontDefineMethodCondition >> violationMessageOn: aStream [

	aStream
		nextPutAll: (', ' join: (self violators collect: [ :each | each name ]));
		nextPutAll: (self violators size = 1
				 ifTrue: [ ' (subclass of ' ]
				 ifFalse: [ ' (subclasses of ' ]);
		nextPutAll: class name;
		nextPutAll: (self violators size = 1
				 ifTrue: [ ') defines the method ' ]
				 ifFalse: [ ') define the method ' ]);
		nextPutAll: selector
]

{ #category : 'accessing' }
ReSubclassesDontDefineMethodCondition >> violators [

	^ violators ifNil: [
		  violators := (class allSubclasses select: [ :each |
			                each directlyDefinesMethod: selector ]) asOrderedCollection ]
]
