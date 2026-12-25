"
I check that renaming a method does not make its senders run another method, defined in a subclass.

Take a class A that defines #old, and a subclass B that inherits it and defines #new. After renaming #old to #new, the calls to #old that reached a B run `B>>#new` instead of the renamed method.

My violators are the classes like B that calls to the old selector can reach:

- for sure, when a method sends the old selector to self or super and the lookup starts in B or below it. My message names one such method.
- possibly, when the receiver is any other expression, or the selector is used as a symbol: its class is not known.

A class that defines or inherits another implementation of the old selector is checked against that one. When nobody can reach the class, it is not a violator.
"
Class {
	#name : 'ReSubclassesDontCaptureRenamedMethodCondition',
	#superclass : 'ReClassesCondition',
	#instVars : [
		'oldSelector',
		'newSelector',
		'renamedClasses',
		'certainSenders'
	],
	#category : 'Refactoring-Conditions',
	#package : 'Refactoring-Conditions'
}

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> addCapturingSubclassesOf: aClass renamedIn: aRenamedClass [
	"Stop at the classes that define the old selector: they are renamed too, and checked on their own."

	aClass subclasses do: [ :each |
			(each directlyDefinesMethod: oldSelector) ifFalse: [
					(each directlyDefinesMethod: newSelector) ifTrue: [ renamedClasses at: each put: aRenamedClass ].
					self addCapturingSubclassesOf: each renamedIn: aRenamedClass ] ]
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> certainSenderReaching: aCapturingClass [
	"Answer a method whose call to the old selector runs the renamed method now and will run the one of aCapturingClass, or nil."

	^ (self model allReferencesTo: oldSelector)
		  detect: [ :each | self isSender: each reaching: aCapturingClass ]
		  ifNone: [ nil ]
]

{ #category : 'accessing' }
ReSubclassesDontCaptureRenamedMethodCondition >> certainSenders [
	"The violators that are reached for sure, each with a method that reaches it."

	certainSenders ifNil: [ self violators ].
	^ certainSenders
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> computeRenamedClasses [
	"Associate each subclass that can capture calls with the class whose method it inherits now."

	renamedClasses := OrderedDictionary new.
	classes do: [ :each |
			(self definingClassesOf: each) do: [ :definer | self addCapturingSubclassesOf: definer renamedIn: definer ] ]
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> definingClassesOf: aClass [
	"A trait has no subclasses: the ones that matter are those of its users, which can be traits too."

	aClass isTrait ifFalse: [ ^ { aClass } ].
	^ (aClass users select: [ :each | each isNotNil and: [ each directlyDefinesMethod: oldSelector ] ]) flatCollect: [ :each |
		  self definingClassesOf: each ]
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> hasPossibleSender [
	"Answer whether the old selector is sent to a receiver whose class is unknown, or used as a symbol."

	^ (self model allReferencesTo: oldSelector) anySatisfy: [ :method |
			  | tree |
			  tree := method parseTree.
			  tree isNil or: [
					  tree allChildren anySatisfy: [ :node |
							  node isMessage
								  ifTrue: [ node selector = oldSelector and: [ node isSelfSend not and: [ node isSuperSend not ] ] ]
								  ifFalse: [ node isLiteralNode and: [ node value = oldSelector ] ] ] ] ]
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> isSender: aMethod reaching: aCapturingClass [

	| sender |
	sender := aMethod modelClass.

	"aCapturingClass runs the method, unless it overrides it."
	(aCapturingClass includesClass: sender) ifTrue: [
			^ (aCapturingClass whichClassIncludesSelector: aMethod selector) = sender and: [
				  self method: aMethod sendsOldSelectorSuchThat: [ :send | send isSelfSend ] ] ].

	(sender includesClass: aCapturingClass) ifFalse: [ ^ false ].
	^ self method: aMethod sendsOldSelectorSuchThat: [ :send |
			  (send isSelfSend and: [ self lookupFrom: sender isCapturedBy: aCapturingClass ]) or: [
				  send isSuperSend and: [ self lookupFrom: sender superclass isCapturedBy: aCapturingClass ] ] ]
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> lookupFrom: aClass isCapturedBy: aCapturingClass [

	^ (aClass whichClassIncludesSelector: oldSelector) = (renamedClasses at: aCapturingClass) and: [
		  (aClass whichClassIncludesSelector: newSelector) = aCapturingClass ]
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> method: aMethod sendsOldSelectorSuchThat: aBlock [

	^ aMethod parseTree
		  ifNil: [ false ]
		  ifNotNil: [ :tree |
			  tree sendNodes anySatisfy: [ :send | send selector = oldSelector and: [ aBlock value: send ] ] ]
]

{ #category : 'private' }
ReSubclassesDontCaptureRenamedMethodCondition >> model [

	^ classes anyOne model
]

{ #category : 'initialization' }
ReSubclassesDontCaptureRenamedMethodCondition >> rename: anOldSelector to: aNewSelector in: aCollectionOfRBClasses [
	"aCollectionOfRBClasses are all the classes whose method is renamed."

	oldSelector := anOldSelector.
	newSelector := aNewSelector.
	self classes: aCollectionOfRBClasses
]

{ #category : 'displaying' }
ReSubclassesDontCaptureRenamedMethodCondition >> violationMessageOn: aStream [
	"End with a space: the messages of several conditions are joined without a separator."

	| possible single |
	self certainSenders keysAndValuesDo: [ :class :sender |
			aStream
				nextPutAll: class name;
				nextPutAll: ' defines #';
				nextPutAll: newSelector;
				nextPutAll: ', and ';
				nextPutAll: sender modelClass name;
				nextPutAll: '>>#';
				nextPutAll: sender selector;
				nextPutAll: ' calls #';
				nextPutAll: oldSelector;
				nextPutAll: ' on self or super: this call will run ';
				nextPutAll: class name;
				nextPutAll: '>>#';
				nextPutAll: newSelector;
				nextPutAll: ' instead of the renamed method of ';
				nextPutAll: (renamedClasses at: class) name;
				nextPutAll: '. ' ].

	possible := self violators reject: [ :each | self certainSenders includesKey: each ].
	possible ifEmpty: [ ^ self ].
	single := possible size = 1.
	aStream
		nextPutAll: (', ' join: (possible collect: [ :each | each name ]));
		nextPutAll: (single ifTrue: [ ' inherits #' ] ifFalse: [ ' inherit #' ]);
		nextPutAll: oldSelector;
		nextPutAll: (single ifTrue: [ ' and defines #' ] ifFalse: [ ' and define #' ]);
		nextPutAll: newSelector;
		nextPutAll: ': calls to #';
		nextPutAll: oldSelector;
		nextPutAll: (single ifTrue: [ ' on its instances' ] ifFalse: [ ' on their instances' ]);
		nextPutAll: ', if any, will no longer run the renamed method. '
]

{ #category : 'accessing' }
ReSubclassesDontCaptureRenamedMethodCondition >> violators [

	violators ifNotNil: [ ^ violators ].

	self computeRenamedClasses.
	certainSenders := OrderedDictionary new.
	renamedClasses keysDo: [ :each |
			(self certainSenderReaching: each) ifNotNil: [ :sender | certainSenders at: each put: sender ] ].

	violators := (renamedClasses isNotEmpty and: [ self hasPossibleSender ])
		             ifTrue: [ renamedClasses keys asOrderedCollection ]
		             ifFalse: [ certainSenders keys asOrderedCollection ].
	^ violators
]
