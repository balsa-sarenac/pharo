"
I am a change manager keeping track of all changes applied by the refactory manager. Typically there is only a single instance of me used in the system, so all changes can be globally added/inspected/ executed and undone/redone.

The size of my undo list is configurable in the settings browser.
"
Class {
	#name : 'ReChangeManager',
	#superclass : 'Object',
	#instVars : [
		'undo',
		'redo',
		'isPerformingRefactoring',
		'changeFactory'
	],
	#classVars : [
		'Instance',
		'UndoSize'
	],
	#category : 'Refactoring-Changes',
	#package : 'Refactoring-Changes'
}

{ #category : 'change - factory' }
ReChangeManager class >> changeFactory [

	^ self instance changeFactory
]

{ #category : 'class initialization' }
ReChangeManager class >> initialize [
	"Renamed in Pharo 14"
	self deprecatedAliases: { #RBRefactoryChangeManager }.
	
	self nuke.
	UndoSize := 20
]

{ #category : 'instance creation' }
ReChangeManager class >> instance [

	^ Instance ifNil: [ Instance := self basicNew initialize ]
]

{ #category : 'world menu' }
ReChangeManager class >> menuCommandOn: aBuilder [
	<worldMenu>
	(aBuilder item: #'Undo last refactoring')
				action: [self instance undoLastRefactoring];
				parent: #Refactoring;
				help: 'Undo last refactoring';
				order: 10;
				iconName: #smallUndo
]

{ #category : 'instance creation' }
ReChangeManager class >> new [

	^ self shouldNotImplement
]

{ #category : 'public' }
ReChangeManager class >> nuke [

	Instance ifNil: [ ^ self ].

	Instance release.
	Instance := nil
]

{ #category : 'class initialization' }
ReChangeManager class >> undoSize [

	^ UndoSize
]

{ #category : 'class initialization' }
ReChangeManager class >> undoSize: anInteger [

	UndoSize := anInteger max: 0
]

{ #category : 'public' }
ReChangeManager class >> unload [

	self nuke
]

{ #category : 'public access' }
ReChangeManager >> addUndo: aRefactoringChange [
	
	undo push: aRefactoringChange.
	undo size > UndoSize
		ifTrue: [ 
			"Remove the element at the bottom of the stack"
			undo removeLast 
		].
	redo := OrderedCollection new
]

{ #category : 'change - factory' }
ReChangeManager >> changeFactory [

	^ changeFactory
]

{ #category : 'private' }
ReChangeManager >> clearUndoRedoList [
	undo := Stack new.
	redo := OrderedCollection new
]

{ #category : 'initialization' }
ReChangeManager >> connectToChanges [

	self class codeChangeAnnouncer weak
		when: PackageTagAnnouncement,
				ClassAdded,
				ClassModifiedClassDefinition,
				ClassRemoved,
				ClassRenamed,
				MethodAdded,
				MethodModified,
				MethodRemoved, 
				ProtocolAnnouncement
		send: #update:
		to: self
]

{ #category : 'initialization' }
ReChangeManager >> disconnectFromChanges [

	self class codeChangeAnnouncer unsubscribe: self
]

{ #category : 'testing' }
ReChangeManager >> hasRedoableOperations [
	^ redo isNotEmpty
]

{ #category : 'testing' }
ReChangeManager >> hasUndoableOperations [
	^ undo isNotEmpty
]

{ #category : 'public access' }
ReChangeManager >> ignoreChangesWhile: aBlock [
	isPerformingRefactoring
		ifTrue: [ ^ aBlock value ].
	isPerformingRefactoring := true.
	^ aBlock ensure: [ isPerformingRefactoring := false ]
]

{ #category : 'initialization' }
ReChangeManager >> initialize [

	super initialize.
	changeFactory := ReChangeFactory new.
	self clearUndoRedoList.
	isPerformingRefactoring := false.
	self connectToChanges
]

{ #category : 'public access' }
ReChangeManager >> performChanges: aRefactoringChangesList [

	| compositeChange |
	aRefactoringChangesList ifEmpty: [ ^ self ].
	compositeChange := ReCompositeChange new.
	compositeChange onSystemEnvironment:
		aRefactoringChangesList first onSystemEnvironment.
	compositeChange changes: aRefactoringChangesList asOrderedCollection.
	^ self performCompositeChange: compositeChange
]

{ #category : 'public access' }
ReChangeManager >> performCompositeChange: aCompositeChange [

	^ self ignoreChangesWhile: [
		| undoChange |
		undoChange := aCompositeChange execute.
		self addUndo: undoChange.
		undoChange ]
]

{ #category : 'public access' }
ReChangeManager >> redoChange [
	^ redo last
]

{ #category : 'public access' }
ReChangeManager >> redoOperation [
	redo ifEmpty: [ ^ nil ].
	^ self ignoreChangesWhile: [
		| change undoChange |
		change := redo last.
		undoChange := change execute.
		redo removeLast.
		undo push: undoChange.
		[ undo size > self class undoSize ] whileTrue: [ undo removeLast ].
		change ]
]

{ #category : 'initialization' }
ReChangeManager >> release [

	self disconnectFromChanges
]

{ #category : 'public access' }
ReChangeManager >> undoChange [

	^ undo pop
]

{ #category : 'menu' }
ReChangeManager >> undoLastRefactoring [
	"Undo the most recently performed refactoring inside a job and return the undone ReChange (or nil if none).
	Note: Prior to Pharo 15 this returned a collection of undone changes from the removed undoPointers mechanism; callers relying on that collection return value should use the returned ReChange directly."

	| undoneChange |
	self hasUndoableOperations ifFalse: [
		InformativeNotification signal: 'There aren''t refactorings to undo.'.
		^ nil ].
	[ undoneChange := self undoOperation ] asJob
		title: 'Refactoring';
		run.
	^ undoneChange
]

{ #category : 'public access' }
ReChangeManager >> undoOperation [

	undo ifEmpty: [ ^ nil ].
	^ self ignoreChangesWhile: [
		| change redoChange |
		"Peek first so the undo stack stays intact if executing the change fails"
		change := undo top.
		redoChange := change execute.
		undo pop.
		redo add: redoChange.
		change ]
]

{ #category : 'updating' }
ReChangeManager >> update: anEvent [

	isPerformingRefactoring ifFalse: [ self clearUndoRedoList ]
]
