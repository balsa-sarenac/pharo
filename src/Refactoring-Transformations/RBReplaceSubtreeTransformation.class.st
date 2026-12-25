"
Replaces a piece of code by another in a method. Internally, this transformation replaces the corresponding subtrees, so they have to be syntactically correct.

Usage:
```
| transformation |
transformation := (RBReplaceSubtreeTransformation
		replace: 'selector := aSelector'
		to: '^ selector'
		inMethod: #selector:from:
		inClass: #RBRemoveMethodTransformation)
		generateChanges.
(StRefactoringPreviewPresenter for: transformation) open
```
"
Class {
	#name : 'RBReplaceSubtreeTransformation',
	#superclass : 'RBMethodTransformation',
	#instVars : [
		'oldSourceCode',
		'newSourceCode',
		'interval'
	],
	#category : 'Refactoring-Transformations-Model',
	#package : 'Refactoring-Transformations',
	#tag : 'Model'
}

{ #category : 'api' }
RBReplaceSubtreeTransformation class >> model: aRBModel replace: oldSourceCode to: newSourceCode inMethod: aSelector inClass: aClass [

	^ self new
		model: aRBModel;
		replace: oldSourceCode
		to: newSourceCode
		inMethod: aSelector
		inClass: aClass;
		yourself
]

{ #category : 'api' }
RBReplaceSubtreeTransformation class >> model: aRBModel replaceInterval: anInterval to: newSourceCode inMethod: aSelector inClass: aClass [

	^ self new
		model: aRBModel;
		replaceInterval: anInterval
		to: newSourceCode
		inMethod: aSelector
		inClass: aClass;
		yourself
]

{ #category : 'api' }
RBReplaceSubtreeTransformation class >> replace: oldSourceCode to: newSourceCode inMethod: aSelector inClass: aClass [

	^ self new
		replace: oldSourceCode
		to: newSourceCode
		inMethod: aSelector
		inClass: aClass;
		yourself
]

{ #category : 'api' }
RBReplaceSubtreeTransformation class >> replaceInterval: anInterval to: newSourceCode inMethod: aSelector inClass: aClass [

	^ self new
		replaceInterval: anInterval
		to: newSourceCode
		inMethod: aSelector
		inClass: aClass;
		yourself
]

{ #category : 'preconditions' }
RBReplaceSubtreeTransformation >> applicabilityPreconditions [

	^ {
		  (RBCondition definesSelector: selector in: self definingClass).
		  (interval
			   ifNil: [ self preconditionSourceCodeIsExtractable ]
			   ifNotNil: [ self preconditionIntervalIsExtractable ]).
		  (RBCondition withBlock: [
			   self parserClass
				   parseExpression: newSourceCode
				   onError: [ :string :pos |
					   self refactoringError: 'Invalid source to add - ' , string ].
			   true ]) }
]

{ #category : 'scripting api - conditions' }
RBReplaceSubtreeTransformation >> checkPreconditions [ 

	self eagerlyCheckApplicabilityPreconditions 
]

{ #category : 'preconditions' }
RBReplaceSubtreeTransformation >> preconditionIntervalIsExtractable [

	^ RBCondition withBlock: [
		  ((self definingClass parseTreeForSelector: selector)
			   extractableNodesIn: interval) ifEmpty: [
			  self refactoringError:
				  'Could not extract code from method ' , selector ].
		  true ]
]

{ #category : 'preconditions' }
RBReplaceSubtreeTransformation >> preconditionSourceCodeIsExtractable [

	^ RBCondition withBlock: [
		  | tree |
		  tree := self parserClass
			          parseExpression: oldSourceCode
			          onError: [ :string :pos |
				          self refactoringError:
					          'Invalid source to extract - ' , string ].
		  tree ifNil: [
			  self refactoringError:
				  'Invalid source to extract - ' , oldSourceCode ].
		  (tree isSequence and: [ tree statements isEmpty ]) ifTrue: [
			  self refactoringError: 'Selected code to extract is empty' ].
		  tree := ((self definingClass parseTreeForSelector: selector)
			           extractSubtreeWith: oldSourceCode) ifNil: [
			          self refactoringError:
				          'Could not extract code from method ' , selector ].
		  true ]
]

{ #category : 'transforming' }
RBReplaceSubtreeTransformation >> privateTransform [
	| tree oldTree newTree |
	interval ifNotNil: [ ^ self replaceNodesInInterval ].
	tree := self definingClass parseTreeForSelector: selector.
	tree ifNil: [ ^ self ].
	oldTree := tree extractSubtreeWith: oldSourceCode.
	oldTree ifNil: [ ^ self ].
	newTree := self parserClass
		parseExpression: newSourceCode
		onError: [ :string :pos | ^ nil ].
	newTree ifNil: [ ^ self ].
	tree := oldTree isSequence
		ifTrue: [ self parseTreeRewriterClass
				replaceStatements: oldTree formattedCode
				with: newSourceCode
				in: tree ]
		ifFalse: [ self parseTreeRewriterClass
				replace: oldTree formattedCode
				with: newSourceCode
				in: tree
				onInterval: tree sourceInterval ].
	self definingClass compileTree: tree
]

{ #category : 'api' }
RBReplaceSubtreeTransformation >> replace: anOldString to: aNewString inMethod: aSelector inClass: aClass [

	self className: aClass.
	selector := aSelector.
	oldSourceCode := anOldString.
	newSourceCode := aNewString
]

{ #category : 'api' }
RBReplaceSubtreeTransformation >> replaceInterval: anInterval to: aNewString inMethod: aSelector inClass: aClass [

	self className: aClass.
	selector := aSelector.
	interval := anInterval.
	newSourceCode := aNewString
]

{ #category : 'transforming' }
RBReplaceSubtreeTransformation >> replaceNodesInInterval [

	| tree nodes |
	tree := self definingClass parseTreeForSelector: selector.
	nodes := tree extractableNodesIn: interval.
	nodes first replaceWith: (self parserClass parseExpression: newSourceCode).
	nodes allButFirstDo: [ :each | each parent removeNode: each ].
	self definingClass compileTree: tree
]
