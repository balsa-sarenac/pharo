"
The receiver is a warning that usually requires the user to validate. This is used in situations where either the behavior of the program will not be strictly preserved or the change may have a wider impact than the user may think.
The action block, if defined, might help the user to resolve the issue.
"
Class {
	#name : 'RBRefactoringWarning',
	#superclass : 'Notification',
	#instVars : [
		'actionBlock',
		'failedPreconditions',
		'refactoring'
	],
	#category : 'Refactoring-Core-Support',
	#package : 'Refactoring-Core',
	#tag : 'Support'
}

{ #category : 'instance creation' }
RBRefactoringWarning class >> for: failingConditions [
	"A warning about failingConditions, not signaled yet."

	| errorStrings |
	errorStrings := String streamContents: [ :aStream |
		                failingConditions do: [ :cond |
			                cond violationMessageOn: aStream ] ].

	^ self new
		failedPreconditions: failingConditions;
		messageText: errorStrings;
		yourself
]

{ #category : 'signalling' }
RBRefactoringWarning class >> signal: aString with: aBlock [
	^ self new
		actionBlock: aBlock;
		signal: aString
]

{ #category : 'signalling' }
RBRefactoringWarning class >> signalFor: failingConditions [

	^ (self for: failingConditions) signal
]

{ #category : 'accessing' }
RBRefactoringWarning >> actionBlock [

	^ actionBlock
]

{ #category : 'accessing' }
RBRefactoringWarning >> actionBlock: anObject [

	actionBlock := anObject
]

{ #category : 'accessing' }
RBRefactoringWarning >> failedPreconditions [

	^ failedPreconditions
]

{ #category : 'accessing' }
RBRefactoringWarning >> failedPreconditions: anObject [

	failedPreconditions := anObject
]

{ #category : 'converting' }
RBRefactoringWarning >> asSingleWarnings [
	"One warning for each condition I report, or only one when I was not created from conditions.
	The answered warnings are new: keeping them does not keep the stack I am signaled on."

	failedPreconditions isEmptyOrNil ifTrue: [ ^ { self copy } ].
	^ failedPreconditions asArray collect: [ :condition |
		  (self class for: { condition })
			  refactoring: refactoring;
			  yourself ]
]

{ #category : 'notification' }
RBRefactoringWarning >> notifyUserOfCommand: aCommand [

	(ConfirmationRequest signal: messageText) ifTrue: [ self resume ]
]

{ #category : 'accessing' }
RBRefactoringWarning >> refactoring [
	"The refactoring that reported me, or nil."

	^ refactoring
]

{ #category : 'accessing' }
RBRefactoringWarning >> refactoring: aRefactoring [

	refactoring := aRefactoring
]

{ #category : 'testing' }
RBRefactoringWarning >> repeats: aWarning [
	"A refactoring can check its preconditions more than once, and then reports the same warnings again.
	The message is not enough to compare: two refactorings can report different problems with the same words."

	^ refactoring == aWarning refactoring and: [ messageText = aWarning messageText ]
]
