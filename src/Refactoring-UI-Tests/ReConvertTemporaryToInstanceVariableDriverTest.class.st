Class {
	#name : 'ReConvertTemporaryToInstanceVariableDriverTest',
	#superclass : 'ReDriverTest',
	#instVars : [
		'testingEnvironment'
	],
	#category : 'Refactoring-UI-Tests-Driver',
	#package : 'Refactoring-UI-Tests',
	#tag : 'Driver'
}

{ #category : 'getter' }
ReConvertTemporaryToInstanceVariableDriverTest >> classToConvertTemporaryToInstanceVariable [

	^ ReClassToConvertTemporaryToInstanceVariable
]

{ #category : 'running' }
ReConvertTemporaryToInstanceVariableDriverTest >> setUp [ 

	super setUp.
	testingEnvironment := RBClassEnvironment classes: self classToConvertTemporaryToInstanceVariable withAllSubclasses 
]

{ #category : 'tests' }
ReConvertTemporaryToInstanceVariableDriverTest >> testConvertTempFailure [

	| driver |
	driver := ReConvertTemporaryToInstanceVariableDriver new.
	self setUpDriver: driver.
	driver class: self classToConvertTemporaryToInstanceVariable selector: #doAction2 variable: 'instVar'.

	driver runRefactoring.

	self assert: driver refactoring changes changes size equals: 0
]

{ #category : 'tests' }
ReConvertTemporaryToInstanceVariableDriverTest >> testConvertTempSuccessfully [

	| driver |
	driver := ReConvertTemporaryToInstanceVariableDriver new.
	self setUpDriver: driver.
	driver class: self classToConvertTemporaryToInstanceVariable selector: #doAction1 variable: 'temp'.

	driver runRefactoring.

	self assert: driver refactoring changes changes size equals: 2.
	
]

{ #category : 'tests' }
ReConvertTemporaryToInstanceVariableDriverTest >> testWarningsOfTheStepsAreShownTogether [
	"The driver shows in one dialog all the warnings that were registered while the changes were created"

	| driver application |
	application := StApplicationForRefactorDriverMock new.
	driver := ReConvertTemporaryToInstanceVariableDriver new.
	self setUpDriver: driver.
	driver application: application.
	driver class: self classToConvertTemporaryToInstanceVariable selector: #doAction1 variable: 'temp'.
	driver configureRefactoring.
	self assert: driver confirmNewWarnings.
	self assert: application shownMessage isNil.

	driver refactoring
		refactoringWarning: 'first problem';
		refactoringWarning: 'second problem'.
	self deny: driver confirmNewWarnings.
	self assert: application shownMessage equals: 'first problem' , String cr , 'second problem'
]
