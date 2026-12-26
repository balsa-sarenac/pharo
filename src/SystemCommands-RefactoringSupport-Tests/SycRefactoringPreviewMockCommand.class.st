"
I am a mock used to simlify testing.
	
A mock is an object that simulates the behavior of a real object or component in a controlled manner. It is used in unit testing to isolate the code being tested from its dependencies, allowing the code to be tested in isolation.
"
Class {
	#name : 'SycRefactoringPreviewMockCommand',
	#superclass : 'Object',
	#instVars : [
		'refactoring'
	],
	#category : 'SystemCommands-RefactoringSupport-Tests',
	#package : 'SystemCommands-RefactoringSupport-Tests'
}

{ #category : 'converting' }
SycRefactoringPreviewMockCommand >> asRefactorings [
	"Always the same refactoring, as the commands that share a model"

	^ { (refactoring ifNil: [ refactoring := SycMockRBRefactoring new ]) }
]
