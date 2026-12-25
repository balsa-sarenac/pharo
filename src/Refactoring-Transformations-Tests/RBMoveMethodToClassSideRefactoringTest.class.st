Class {
	#name : 'RBMoveMethodToClassSideRefactoringTest',
	#superclass : 'RBAbstractTransformationTest',
	#category : 'Refactoring-Transformations-Tests-Test',
	#package : 'Refactoring-Transformations-Tests',
	#tag : 'Test'
}

{ #category : 'instance creation' }
RBMoveMethodToClassSideRefactoringTest >> conflictingMoves [
	"Two refactorings that share the model, each moving a method that the class side already defines"

	| metaclass |
	metaclass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	metaclass compile: 'caller ^ self new' classified: { #example }.
	metaclass compile: 'threeElementPoint ^ self new' classified: { #example }.
	^ { RBClassDataForRefactoringTest >> #caller. RBClassDataForRefactoringTest >> #threeElementPoint } collect: [ :m |
		  ReMoveMethodToClassSideRefactoring model: model method: m class: m origin ]
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testAbandonedRefactoringKeepsNoWarning [

	self should: [ self conflictingMoves first generateChanges ] raise: RBRefactoringWarning.
	self assertEmpty: model warnings
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testCompositeDoesNotRepeatWarningsThatADriverShowed [
	"Drivers ask for the failed preconditions, show them, and then only transform"

	| composite |
	composite := ReCompositeRefactoring new
		             model: model;
		             refactorings: self conflictingMoves;
		             yourself.
	self assert: composite failedBreakingChangePreconditions size equals: 2.
	self shouldnt: [ composite privateTransform ] raise: RBRefactoringWarning.
	self assert: model warnings size equals: 2
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testCompositeSignalsItsWarningsBeforeTheErrorOfALaterStep [

	| signaled failing |
	failing := ReRenameArgumentOrTemporaryRefactoring
		           model: model
		           rename: 'thisVariableDoesNotExist'
		           to: 'other'
		           in: #RBClassDataForRefactoringTest
		           selector: #caller.
	signaled := OrderedCollection new.
	[ (ReCompositeRefactoring new
		  model: model;
		  refactorings: { self conflictingMoves first. failing }) generateChanges ]
		on: RBRefactoringWarning , RBRefactoringError
		do: [ :ex |
			signaled add: ex class.
			ex isResumable
				ifTrue: [ ex resume ]
				ifFalse: [ ex return ] ].
	self assert: signaled asArray equals: { RBRefactoringWarning. RBRefactoringError }.
	self assertEmpty: model warnings
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testCompositeWarningsAreKeptOnceInTheModel [
	"Both conflicts are reported in one warning, when the changes of both moves are in the model"

	| moves signaled |
	moves := self conflictingMoves.
	signaled := 0.
	[ (ReCompositeRefactoring new
		  model: model;
		  refactorings: moves) generateChanges ]
		on: RBRefactoringWarning
		do: [ :warning |
			signaled := signaled + 1.
			self assert: warning failedPreconditions size equals: 2.
			self assert: model changes changes notEmpty.
			warning resume ].
	self assert: signaled equals: 1.
	self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: moves.
	self assert: (model warnings allSatisfy: [ :each | each failedPreconditions size = 1 ])
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testCompositeReportsWarningsThatItsOwnChangesCause [
	"Nothing conflicts at first. The second move conflicts with the method that the first one added"

	| method moves composite signaled |
	method := RBClassDataForRefactoringTest >> #threeElementPoint.
	moves := (1 to: 2) collect: [ :i |
		         ReMoveMethodToClassSideRefactoring model: model method: method class: method origin ].
	composite := ReCompositeRefactoring new
		             model: model;
		             refactorings: moves;
		             yourself.
	self assertEmpty: composite failedBreakingChangePreconditions.
	signaled := OrderedCollection new.
	[ composite generateChanges ]
		on: RBRefactoringWarning
		do: [ :warning |
			signaled add: warning.
			warning resume ].
	self assert: signaled size equals: 1.
	self assert: signaled first failedPreconditions size equals: 1.
	self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: { moves second }
]

{ #category : 'tests' }
RBMoveMethodToClassSideRefactoringTest >> testFailureCompositeMoveDetectsExistingMethodUpFront [
	"Moving m1 and m2 together, with m2 already on the class side: the conflict is reported before any change is applied, so nothing is moved in the system, not even m1"

	| composite metaclass |
	metaclass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	metaclass compile: 'threeElementPoint ^ self new' classified: { #example }.
	composite := ReCompositeRefactoring new
		model: model;
		refactorings: ({ RBClassDataForRefactoringTest >> #caller. RBClassDataForRefactoringTest >> #threeElementPoint } collect: [ :m |
			ReMoveMethodToClassSideRefactoring model: model method: m class: m origin ]).
	self assert: composite failedBreakingChangePreconditions size equals: 1.
	self should: [ composite generateChanges ] raise: RBRefactoringWarning.
	self deny: (RBClassDataForRefactoringTest class includesSelector: #caller).
	self assert: (RBClassDataForRefactoringTest includesSelector: #caller)
]

{ #category : 'tests - failures' }
RBMoveMethodToClassSideRefactoringTest >> testFailureExistsMethodInClassSide [

	| method aMetaClass refactoring |
	method := RBClassDataForRefactoringTest >> ('threeElement' , 'Point') asSymbol.
	refactoring := ReMoveMethodToClassSideRefactoring
		               method: method
		               class: RBClassDataForRefactoringTest.
	model := refactoring model.
	
	aMetaClass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	
	aMetaClass
		compile: 'threeElementPoint ^ self new'
		classified: { #example }.

	self 
		should: [ refactoring checkBreakingChangePreconditions ]
		raise: RBRefactoringWarning
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testIndependentRefactoringsKeepTheirWarningsInTheSharedModel [

	| moves |
	moves := self conflictingMoves.
	moves do: [ :each | self proceedThroughWarning: [ each generateChanges ] ].
	self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: moves
]

{ #category : 'tests - failures' }
RBMoveMethodToClassSideRefactoringTest >> testMoveMethodToClassSideIsOk [

	| method refactoring changes |
	method := RBClassDataForRefactoringTest >> ('threeElement' , 'Point') asSymbol.
	refactoring := ReMoveMethodToClassSideRefactoring
		               method: method
		               class: RBClassDataForRefactoringTest.
	changes := refactoring generateChanges changes.
	self assert: changes size equals: 3
	

]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testUpFrontCompositeWarningsNameTheRefactoringThatFailed [

	| moves signaled |
	moves := self conflictingMoves.
	signaled := OrderedCollection new.
	[ (ReUpFrontPreconditionCheckingCompositeRefactoring new
		  model: model;
		  refactorings: moves) generateChanges ]
		on: RBRefactoringWarning
		do: [ :warning |
			signaled add: warning.
			warning resume ].
	self assert: signaled size equals: 1.
	self assert: signaled first failedPreconditions size equals: 2.
	self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: moves.
	self assert: (model warnings collect: [ :each | each messageText ]) asSet size equals: 1
]
