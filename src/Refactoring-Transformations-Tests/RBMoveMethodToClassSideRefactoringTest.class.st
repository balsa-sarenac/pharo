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
RBMoveMethodToClassSideRefactoringTest >> testCompositeDoesNotWarnWhenAPreviousStepSolvesTheProblem [

	| move |
	move := self conflictingMoves first.
	(ReCompositeRefactoring new
		 model: model;
		 refactorings: {
				 (RBRemoveMethodTransformation model: model selector: #caller from: RBClassDataForRefactoringTest name , ' class').
				 move };
		 yourself) generateChanges.
	self assertEmpty: model warnings
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testCompositeRegistersOneWarningForEachFailedRefactoring [
	"Both warnings have the same text, but they are about different refactorings"

	{ ReCompositeRefactoring. ReUpFrontPreconditionCheckingCompositeRefactoring } do: [ :compositeClass |
		| moves composite |
		model := self defaultNamespaceClass new.
		moves := self conflictingMoves.
		composite := compositeClass new
			             model: model;
			             refactorings: moves;
			             yourself.
		self shouldnt: [ composite generateChanges ] raise: RBRefactoringWarning.
		self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: moves.
		self assert: (model warnings collect: [ :each | each messageText ] as: Set) size equals: 1.
		self assert: (composite breakingChangeWarnings allSatisfy: [ :each | moves includes: each refactoring ]) ]
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testExecuteSignalsAllWarningsOnceBeforeApplying [
	"Not resuming the only warning abandons the refactoring: the system does not change"

	| composite signaled |
	composite := ReCompositeRefactoring new
		             model: model;
		             refactorings: self conflictingMoves;
		             yourself.
	signaled := OrderedCollection new.
	[ composite execute ] on: RBRefactoringWarning do: [ :warning | signaled add: warning ].
	self assert: signaled size equals: 1.
	self assert: signaled first failedPreconditions size equals: 2.
	self deny: composite changes changes isEmpty.
	self assert: (RBClassDataForRefactoringTest includesSelector: #caller)
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testExecuteSignalsWarningsBeforeTheErrorOfALaterStep [

	| composite signaled |
	composite := ReCompositeRefactoring new
		             model: model;
		             refactorings: {
				             self conflictingMoves first.
				             (RBRemoveMethodTransformation model: model selector: #thisMethodDoesNotExist from: RBClassDataForRefactoringTest name) };
		             yourself.
	signaled := OrderedCollection new.
	self
		should: [
			[ composite execute ] on: RBRefactoringWarning do: [ :warning |
				signaled add: warning.
				warning resume ] ]
		raise: RBRefactoringError.
	self assert: signaled size equals: 1
]

{ #category : 'tests' }
RBMoveMethodToClassSideRefactoringTest >> testFailureCompositeMoveDetectsExistingMethodUpFront [
	"Moving m1 and m2 together, with m2 already on the class side: the conflict can be asked for before any change"

	| composite metaclass |
	metaclass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	metaclass compile: 'threeElementPoint ^ self new' classified: { #example }.
	composite := ReCompositeRefactoring new
		model: model;
		refactorings: ({ RBClassDataForRefactoringTest >> #caller. RBClassDataForRefactoringTest >> #threeElementPoint } collect: [ :m |
			ReMoveMethodToClassSideRefactoring model: model method: m class: m origin ]).
	self assert: composite failedBreakingChangePreconditions size equals: 1.
	self assertEmpty: model warnings.
	self deny: (metaclass directlyDefinesMethod: #caller).
	self assert: ((model classNamed: RBClassDataForRefactoringTest name) directlyDefinesMethod: #caller)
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

	refactoring checkBreakingChangePreconditions.
	self assert: model warnings size equals: 1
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
