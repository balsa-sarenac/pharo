"
The receiver is a warning that usually requires the user to validate. This is used in situations where either the behavior of the program will not be strictly preserved or the change may have a wider impact than the user may think.
The action block, if defined, might help the user to resolve the issue.
"
Class {
	#name : 'RBRefactoringWarning',
	#superclass : 'Notification',
	#instVars : [
		'actionBlock',
		'failedPreconditions'
	],
	#category : 'Refactoring-Core-Support',
	#package : 'Refactoring-Core',
	#tag : 'Support'
}

{ #category : 'signalling' }
RBRefactoringWarning class >> signal: aString with: aBlock [
	^ self new
		actionBlock: aBlock;
		signal: aString
]

{ #category : 'signalling' }
RBRefactoringWarning class >> signalFor: failingConditions [
	| errorStrings |
	errorStrings := String streamContents: [ :aStream |
		                failingConditions do: [ :cond |
			                cond violationMessageOn: aStream ] ].
	
	^ self new
		failedPreconditions: failingConditions;
		messageText: errorStrings;
		signal	
]

{ #category : 'signalling' }
RBRefactoringWarning class >> signalAll: warnings [
	"Signal only one warning that reports all warnings, if there are any"

	warnings ifEmpty: [ ^ self ].
	^ self new signal: (self textOf: warnings)
]

{ #category : 'utilities' }
RBRefactoringWarning class >> textOf: warnings [

	^ String cr join: (warnings collect: [ :each | each messageText ])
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

{ #category : 'notification' }
RBRefactoringWarning >> notifyUserOfCommand: aCommand [

	(ConfirmationRequest signal: messageText) ifTrue: [ self resume ]
]
