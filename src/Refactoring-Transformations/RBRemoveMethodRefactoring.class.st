"
I am a refactoring for removing a method.

My preconditions verify that this method is not referenced anywhere.
"
Class {
	#name : 'RBRemoveMethodRefactoring',
	#superclass : 'RBMethodRefactoring',
	#instVars : [
		'selector',
		'transformation'
	],
	#category : 'Refactoring-Transformations',
	#package : 'Refactoring-Transformations'
}

{ #category : 'instance creation' }
RBRemoveMethodRefactoring class >> model: aRBNamespace selector: aSelector from: aClass [

	^ self new
		  model: aRBNamespace;
		  selector: aSelector from: aClass;
		  yourself
]

{ #category : 'instance creation' }
RBRemoveMethodRefactoring class >> selector: aSelector from: aClass [

	^ self new
		selector: aSelector from: aClass
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> applicabilityPreconditions [ 

	^ transformation applicabilityPreconditions
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> breakingChangePreconditions [

	^ {
		  self preconditionSuperMethods.
		  (RBCondition
			   withBlock: [ self senders isEmpty ]
			   errorString: 'Method has senders, proceeding will cause existing message sends to signal DNU') }
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> checkSuperMethods [
	"Register a warning if removing a method that only does a super send can change the behavior"

	self superMethodsWarning ifNotNil: [ :message | self refactoringWarning: message ]
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> justSendsSuper: aSelector [

	| matcher parseTree superclass |
	matcher := self parseTreeSearcherClass justSendsSuper.
	parseTree := class parseTreeForSelector: aSelector.
	( matcher executeTree: parseTree initialAnswer: false )
		ifFalse: [ ^ false ].
	parseTree lastIsReturn
		ifTrue: [ ^ true ].
	superclass := class superclass whichClassIncludesSelector: aSelector.
	superclass ifNil: [ ^ true ].	"Since there isn't a superclass that implements the message, we can
								 delete it since it would be an error anyway."
	parseTree := superclass parseTreeForSelector: aSelector.
	matcher := self parseTreeSearcher.
	matcher
		matches: '^``@object'
		do: [ :aNode :answer |
			answer
				add: aNode value;
				yourself
			].
	matcher executeTree: parseTree initialAnswer: Set new.
	^ ( matcher answer anySatisfy: [ :each | each isSelfVariable not ]) not
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> preconditions [

	^ self applicabilityPreconditions & self breakingChangePreconditions 
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> preconditionSuperMethods [

	| condition |
	condition := RBCondition new.
	^ condition
		  withBlock: [
			  | message |
			  message := self superMethodsWarning.
			  "errorMacro expands macros again, so a < of a selector has to be escaped"
			  message ifNotNil: [ condition errorMacro: (message copyReplaceAll: '<' with: '%<') ].
			  message isNil ];
		  yourself
]

{ #category : 'transforming' }
RBRemoveMethodRefactoring >> privateTransform [
	 
	transformation privateTransform
]

{ #category : 'actions' }
RBRemoveMethodRefactoring >> removeMethodChanges [
	"Pay attention, don't call directly since this method skips preconditions. This should only be called by drivers when the preconditions have been met."

	self privateTransform.
	^ self changes
]

{ #category : 'accessing' }
RBRemoveMethodRefactoring >> selector [
	^ selector
]

{ #category : 'initialization' }
RBRemoveMethodRefactoring >> selector: aSelector from: aClass [

	class := self classObjectFor: aClass.
	selector := aSelector.
	transformation := RBRemoveMethodTransformation
		                  model: self model
		                  selector: selector
		                  from: aClass
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> senders [

	^ self sendersExcluding: { selector }
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> sendersExcluding: aSelectorsCollection [

	| occurrences |
	occurrences := OrderedCollection new.
	self 
		model allReferencesTo: selector
		do: [ :aRBMethod | 
			(aSelectorsCollection includes: aRBMethod selector) ifFalse: [
				occurrences add: selector -> aRBMethod ]].
	^ occurrences
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> sendersOf: aSelector [

	| occurrences |
	occurrences := OrderedCollection new.
	self model allReferencesTo: aSelector do: [ :aRBMethod | occurrences add: aRBMethod selector -> aRBMethod ]. 
	^ occurrences
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> superclassEquivalentlyDefines: aSelector [

	| superTree myTree |
	class superclass ifNil: [ ^ false ].
	superTree := class superclass parseTreeForSelector: aSelector.
	myTree := class parseTreeForSelector: aSelector.
	( superTree isNil or: [ myTree isNil ] )
		ifTrue: [ ^ false ].
	^ superTree equalTo: myTree exceptForVariables: #()
]

{ #category : 'preconditions' }
RBRemoveMethodRefactoring >> superMethodsWarning [
	"Answer why removing a method that only does a super send can change the behavior, or nil if there is no problem"

	| occurrences callers |
	(self justSendsSuper: selector) ifFalse: [ ^ nil ].

	(self superclassEquivalentlyDefines: selector) ifTrue: [
		(class parseTreeForSelector: selector) superMessages ifEmpty: [ ^ nil ].
		^ 'Although <1s> is equivalent to a superclass method,<n>it contains a super send so it might modify behavior.<n>Proceed anyway?'
			  expandMacrosWith: selector ].

	occurrences := self sendersOf: selector.
	occurrences ifEmpty: [ ^ nil ].
	callers := occurrences collect: [ :each | each value ].
	^ callers size = 1
		  ifTrue: [ 'Possible call to <2s> in <1p><n>Browse references?' expandMacrosWith: callers first modelClass with: selector ]
		  ifFalse: [ 'Possible call to <2s> in <1p> methods.<n>Browse references?' expandMacrosWith: callers size with: selector ]
]
