"
I represent a sequence of refactorings that are executed one after the others.
I will fail on the first one that fails. 
"
Class {
	#name : 'ReCompositeRefactoring',
	#superclass : 'ReRefactoring',
	#instVars : [
		'refactorings',
		'reportedMessages'
	],
	#category : 'Refactoring-Transformations',
	#package : 'Refactoring-Transformations'
}

{ #category : 'preconditions' }
ReCompositeRefactoring >> breakingChangePreconditions [
	"Return the list of the all the breakingChangePreconditions of the composite"

	^ refactorings flatCollect: [ :each |
		  each breakingChangePreconditions ]
]

{ #category : 'preconditions' }
ReCompositeRefactoring >> failedBreakingChangePreconditions [
	"Whoever asks for the failed preconditions reports them to the user.
	Remember their messages, to not report them again when my refactorings check their preconditions."

	| failed |
	failed := super failedBreakingChangePreconditions.
	reportedMessages := failed collect: [ :each | (RBRefactoringWarning for: { each }) messageText ] as: Bag.
	^ failed
]

{ #category : 'transforming' }
ReCompositeRefactoring >> generateChangesOfRefactorings [

	refactorings do: [ :each | each generateChanges ]
]

{ #category : 'private' }
ReCompositeRefactoring >> newWarningsIn: warnings [
	"Two refactorings can fail with the same message, so count how many times each message was reported."

	| reported |
	reported := reportedMessages ifNil: [ Bag new ] ifNotNil: [ reportedMessages copy ].
	^ warnings select: [ :each |
		  | isNew |
		  isNew := (reported includes: each messageText) not.
		  isNew ifFalse: [ reported remove: each messageText ].
		  isNew ]
]

{ #category : 'preconditions' }
ReCompositeRefactoring >> preconditions [
	"Return the list of all the preconditions."
	
	^ self applicabilityPreconditions , self breakingChangePreconditions
]

{ #category : 'preparation' }
ReCompositeRefactoring >> prepareForInteractiveMode [
	self 
]

{ #category : 'transforming' }
ReCompositeRefactoring >> privateTransform [
	"My refactorings check their preconditions again, on the model as the previous ones left it.
	Report only the warnings that are new since the failed preconditions were asked for, once and together."

	self
		collectWarningsDuring: [ self generateChangesOfRefactorings ]
		andSignal: [ :warnings | self newWarningsIn: warnings ]
]

{ #category : 'transforming' }
ReCompositeRefactoring >> privateTransform2 [

	refactorings do: [ :each | each privateTransform ]
]

{ #category : 'testing' }
ReCompositeRefactoring >> recordsOwnWarnings [
	"My warnings are those of my refactorings. They check their preconditions again when I execute them, and record their own warnings then."

	^ false
]

{ #category : 'accessing' }
ReCompositeRefactoring >> refactorings [

	^ refactorings
]

{ #category : 'accessing' }
ReCompositeRefactoring >> refactorings: aCollection [

	refactorings := aCollection
]
