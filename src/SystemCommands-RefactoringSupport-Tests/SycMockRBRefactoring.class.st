"
I am a mock to emulate a RBRefactoring
"
Class {
	#name : 'SycMockRBRefactoring',
	#superclass : 'Object',
	#instVars : [
		'environment',
		'warnings'
	],
	#category : 'SystemCommands-RefactoringSupport-Tests',
	#package : 'SystemCommands-RefactoringSupport-Tests'
}

{ #category : 'accessing' }
SycMockRBRefactoring >> changesToDisplayIn: aBrowser [
	^ aBrowser scopeDropList selectedItem content
]

{ #category : 'warnings' }
SycMockRBRefactoring >> collectWarningsDuring: aBlock [
	"I am my own model"

	^ aBlock on: RBRefactoringWarning do: [ :warning |
		  self warnings add: warning.
		  warning resume ]
]

{ #category : 'accessing' }
SycMockRBRefactoring >> environment [
	^ environment
]

{ #category : 'accessing' }
SycMockRBRefactoring >> environment: anEnvironement [

	environment := anEnvironement
]

{ #category : 'accessing' }
SycMockRBRefactoring >> generateChanges [

	RBRefactoringWarning signal: 'mock warning'
]

{ #category : 'accessing' }
SycMockRBRefactoring >> model [
	^ self
]

{ #category : 'accessing' }
SycMockRBRefactoring >> model: aRBNamespace [
	^ self
]

{ #category : 'warnings' }
SycMockRBRefactoring >> warnings [

	^ warnings ifNil: [ warnings := OrderedCollection new ]
]
