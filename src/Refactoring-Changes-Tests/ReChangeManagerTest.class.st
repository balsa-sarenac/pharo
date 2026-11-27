Class {
	#name : 'ReChangeManagerTest',
	#superclass : 'TestCase',
	#instVars : [
		'manager'
	],
	#category : 'Refactoring-Changes-Tests',
	#package : 'Refactoring-Changes-Tests'
}

{ #category : 'private' }
ReChangeManagerTest >> newMockChange [
	^ ReChangeMock new
]

{ #category : 'running' }
ReChangeManagerTest >> setUp [
	super setUp.
	ReChangeManager nuke.
	manager := ReChangeManager instance
]

{ #category : 'tests' }
ReChangeManagerTest >> testAddUndoAddsTheChangeToTheUndoStackAndEmptiesTheRedoCollection [

	| change |
	change := self newMockChange.
	manager addUndo: change.

	self assert: manager undoChange equals: change
]

{ #category : 'tests' }
ReChangeManagerTest >> testAddUndoWhenTheUndoStackIsFullCorrectlyPutsTheChangeAtTheStackTop [

	| change undoSize |
	undoSize := ReChangeManager undoSize.
	"Fill the undo stack to the top"
	1 to: undoSize do: [ :i | manager addUndo: self newMockChange ].
	"Put an extra element to the undo stack"
	change := self newMockChange.
	manager addUndo: change.

	self assert: manager undoChange equals: change
]

{ #category : 'tests' }
ReChangeManagerTest >> testChangeFactoryIsCorrectlyInitialized [

	self assert: ReChangeManager changeFactory isNotNil
]

{ #category : 'tests' }
ReChangeManagerTest >> testRedoOperationExecutesTheCorrectChange [

	| change1 change2 |
	change1 := self newMockChange.
	change2 := self newMockChange.
	
	manager addUndo: change1.
	manager addUndo: change2.
	manager undoOperation.
	manager undoOperation.
	
	self assert: manager redoChange equals: change1.
	manager redoOperation.
	self assert: manager redoChange equals: change2.
	manager redoOperation.
	self deny: manager hasRedoableOperations. 
]

{ #category : 'tests' }
ReChangeManagerTest >> testRedoOperationFailurePreservesUndoAndRedoStacks [

	| change1 failingRedo |
	change1 := self newMockChange.
	failingRedo := ReBlockChangeMock onExecute: [
		ReBlockChangeMock onExecute: [ Error signal: 'redo failed' ] ].

	manager addUndo: change1.
	manager addUndo: failingRedo.
	manager undoOperation.

	self should: [ manager redoOperation ] raise: Error.
	self assert: manager hasRedoableOperations.
	self assert: manager undoChange equals: change1
]

{ #category : 'tests' }
ReChangeManagerTest >> testRedoOperationWithNonEmptyUndoStackPushesToTop [

	| change1 change2 change3 |
	change1 := self newMockChange name: '1'; yourself.
	change2 := self newMockChange name: '2'; yourself.
	change3 := self newMockChange name: '3'; yourself.

	manager addUndo: change1.
	manager addUndo: change2.
	manager addUndo: change3.

	"Undo only the top change (change3), leaving change2 and change1 on the undo stack"
	manager undoOperation.
	self assert: manager redoChange equals: change3.

	"Redo change3; it must go back on TOP of undo (above change2), not at the bottom"
	manager redoOperation.
	self deny: manager hasRedoableOperations.

	manager undoOperation.
	self assert: manager redoChange equals: change3.
	manager undoOperation.
	self assert: manager redoChange equals: change2.
	manager undoOperation.
	self assert: manager redoChange equals: change1
]

{ #category : 'tests' }
ReChangeManagerTest >> testRedoingAndUndoingAnOperationExecutesTheCorrectChange [

	| change1 change2 |
	change1 := self newMockChange.
	change2 := self newMockChange.
	
	manager addUndo: change1.
	manager addUndo: change2.
	manager undoOperation.
	manager undoOperation.
	
	self assert: manager redoChange equals: change1.
	manager redoOperation.
	self assert: manager redoChange equals: change2.
	manager undoOperation.
	self assert: manager redoChange equals: change1
]

{ #category : 'tests' }
ReChangeManagerTest >> testUndoOperationAddsTheChangeToTheRedoCollection [

	| change |
	change := self newMockChange.
	manager addUndo: change.

	self deny: manager hasRedoableOperations.

	manager undoOperation.

	self assert: manager hasRedoableOperations.
	self assert: manager redoChange equals: change
]

{ #category : 'tests' }
ReChangeManagerTest >> testUndoOperationAddsTheChangeToTheRedoCollectionInTheCorrectOrder [

	| change1 change2 |
	change1 := self newMockChange.
	change2 := self newMockChange.
	manager addUndo: change1.
	manager addUndo: change2.
	
	self deny: manager hasRedoableOperations.
	
	manager undoOperation.
	self assert: manager redoChange equals: change2.
	
	manager undoOperation.
	self assert: manager redoChange equals: change1
]

{ #category : 'tests' }
ReChangeManagerTest >> testUndoOperationFailurePreservesUndoAndRedoStacks [

	| failingUndo |
	failingUndo := ReBlockChangeMock onExecute: [ Error signal: 'undo failed' ].
	manager addUndo: failingUndo.

	self should: [ manager undoOperation ] raise: Error.
	self assert: manager hasUndoableOperations.
	self deny: manager hasRedoableOperations.
	self assert: manager undoChange equals: failingUndo
]

{ #category : 'tests' }
ReChangeManagerTest >> testUndoOperationWhenTheUndoStackIsEmptyPreservesTheUndoStackAndTheRedoCollectionEmpty [

	"Ensure that the undo stack and the redo collection are empty"
	self deny: manager hasUndoableOperations.
	self deny: manager hasRedoableOperations.
	manager undoOperation.
	"Both should remain empty"
	self deny: manager hasUndoableOperations.
	self deny: manager hasRedoableOperations
]
