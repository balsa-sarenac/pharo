Class {
	#name : 'ReChangeManagerPerformChangesTest',
	#superclass : 'TestCase',
	#instVars : [
		'manager'
	],
	#category : 'Refactoring-Changes-Tests',
	#package : 'Refactoring-Changes-Tests'
}

{ #category : 'instance creation' }
ReChangeManagerPerformChangesTest >> listOfMockChangesWithSize: aNumber [

	^ (1 to: aNumber) collect: [ :i | ReChangeMock new name: i asString ]
]

{ #category : 'instance creation' }
ReChangeManagerPerformChangesTest >> newMockChange [

	^ ReChangeMock new
]

{ #category : 'running' }
ReChangeManagerPerformChangesTest >> setUp [

	super setUp.
	ReChangeManager nuke.
	manager := ReChangeManager instance
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testPerformChanges [

	| changes |
	changes := self listOfMockChangesWithSize: 5.
	manager performChanges: changes.
	
	manager undoLastRefactoring.
	
	self deny: manager hasUndoableOperations
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testPerformChangesAcceptsArray [

	| change1 change2 undoneChange |
	change1 := self newMockChange name: '1'; yourself.
	change2 := self newMockChange name: '2'; yourself.
	manager performChanges: { change1. change2 }.

	undoneChange := manager undoLastRefactoring.

	self assertCollection: undoneChange changes asArray equals: { change2. change1 }.
	self deny: manager hasUndoableOperations
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testPerformChangesWhenChangesBiggerThanUndoSizeExpectCorrectChangesUndone [

	| changes undoneChange |
	changes := self listOfMockChangesWithSize: manager class undoSize + 1.
	manager performChanges: changes.
	
	undoneChange := manager undoLastRefactoring.
	
	self assertCollection: undoneChange changes asArray equals: changes reversed asArray
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testPerformChangesWhenChangesSmallerThanUndoSizeExpectCorrectChangesUndone [

	| changes undoneChange |
	changes := self listOfMockChangesWithSize: 5.
	manager performChanges: changes.
	
	undoneChange := manager undoLastRefactoring.
	
	self assertCollection: undoneChange changes asArray equals: changes reversed asArray
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testPerformCompositeChangeRollsBackOnErrorWithoutAddingUndo [

	| events composite |
	events := OrderedCollection new.
	composite := ReCompositeChange new.
	composite addChange: (ReBlockChangeMock onExecute: [
		events add: #exec1.
		ReBlockChangeMock onExecute: [ events add: #undo1 ] ]).
	composite addChange: (ReBlockChangeMock onExecute: [
		events add: #exec2.
		ReBlockChangeMock onExecute: [ events add: #undo2 ] ]).
	composite addChange: (ReBlockChangeMock onExecute: [
		events add: #exec3Fail.
		Error signal: 'boom' ]).
	composite addChange: (ReBlockChangeMock onExecute: [
		events add: #exec4ShouldNotRun ]).

	self should: [ manager performCompositeChange: composite ] raise: Error.
	self assert: events asArray equals: #( exec1 exec2 exec3Fail undo2 undo1 ).
	self deny: manager hasUndoableOperations.

	"Verify isPerformingRefactoring was reset so subsequent external changes still clear history"
	manager addUndo: self newMockChange.
	manager update: nil.
	self deny: manager hasUndoableOperations
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testRollbackContinuesAndPreservesOriginalErrorWhenUndoFails [

	| events composite caughtError |
	events := OrderedCollection new.
	composite := ReCompositeChange new.
	composite addChange: (ReBlockChangeMock onExecute: [
		events add: #exec1.
		ReBlockChangeMock onExecute: [ events add: #undo1 ] ]).
	composite addChange: (ReBlockChangeMock onExecute: [
		events add: #exec2.
		ReBlockChangeMock onExecute: [
			events add: #undo2Fail.
			Error signal: 'rollback failure' ] ]).
	composite addChange: (ReBlockChangeMock onExecute: [
		events add: #exec3Fail.
		Error signal: 'original failure' ]).

	[ manager performCompositeChange: composite ]
		on: Error
		do: [ :err | caughtError := err ].

	self assert: caughtError isNotNil.
	self assert: caughtError messageText equals: 'original failure'.
	self assert: events asArray equals: #( exec1 exec2 exec3Fail undo2Fail undo1 ).
	self deny: manager hasUndoableOperations
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testUndoLastRefactoringIgnoresCodeChangeAnnouncementsDuringUndo [

	| change1 change2 |
	change1 := manager changeFactory
		addMethodSource: 'tempUndoTestMethod1 ^ 1'
		in: ReChangeMock
		classified: #testing.
	change2 := manager changeFactory
		addMethodSource: 'tempUndoTestMethod2 ^ 2'
		in: ReChangeMock
		classified: #testing.

	[
		manager performChanges: { change1 }.
		manager performChanges: { change2 }.
		self assert: (ReChangeMock includesSelector: #tempUndoTestMethod1).
		self assert: (ReChangeMock includesSelector: #tempUndoTestMethod2).

		manager undoLastRefactoring.
		self assert: (ReChangeMock includesSelector: #tempUndoTestMethod1).
		self deny: (ReChangeMock includesSelector: #tempUndoTestMethod2).
		self assert: manager hasUndoableOperations.
		self assert: manager hasRedoableOperations.

		manager undoLastRefactoring.
		self deny: (ReChangeMock includesSelector: #tempUndoTestMethod1).
		self deny: manager hasUndoableOperations
	] ensure: [
		#( #tempUndoTestMethod1 #tempUndoTestMethod2 ) do: [ :selector |
			(ReChangeMock includesSelector: selector) ifTrue: [
				ReChangeMock removeSelector: selector ] ] ]
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testUndoLastRefactoringMultipleTimesUndoesOneRefactoringAtATime [

	| changes1 changes2 changes3 undone3 undone2 undone1 |
	changes1 := self listOfMockChangesWithSize: 2.
	changes2 := self listOfMockChangesWithSize: 3.
	changes3 := self listOfMockChangesWithSize: 1.

	manager performChanges: changes1.
	manager performChanges: changes2.
	manager performChanges: changes3.

	undone3 := manager undoLastRefactoring.
	self assertCollection: undone3 changes asArray equals: changes3 reversed asArray.
	self assert: manager hasUndoableOperations.
	self assert: manager hasRedoableOperations.

	undone2 := manager undoLastRefactoring.
	self assertCollection: undone2 changes asArray equals: changes2 reversed asArray.
	self assert: manager hasUndoableOperations.

	undone1 := manager undoLastRefactoring.
	self assertCollection: undone1 changes asArray equals: changes1 reversed asArray.
	self deny: manager hasUndoableOperations
]

{ #category : 'tests' }
ReChangeManagerPerformChangesTest >> testUndoLastRefactoringWhenEmptySignalsInformativeNotification [

	| notified result |
	notified := false.
	[ result := manager undoLastRefactoring ]
		on: InformativeNotification
		do: [ :notification |
			notified := true.
			notification resume ].

	self assert: notified.
	self assert: result isNil.
	self deny: manager hasUndoableOperations
]
