"
I'm a composite that evaluates all the applicability preconditions and breaking changes of all the composed refactorings upfront e.g. before performing the actual sequence of refactorings. 

So do not use me if your sequence has side effects you rely on later on the following refactorings.
"
Class {
	#name : 'ReUpFrontPreconditionCheckingCompositeRefactoring',
	#superclass : 'ReCompositeRefactoring',
	#category : 'Refactoring-Transformations',
	#package : 'Refactoring-Transformations'
}

{ #category : 'preconditions' }
ReUpFrontPreconditionCheckingCompositeRefactoring >> applicabilityPreconditions [
	"Return the list of the all the applicabilityPreconditions of the composite"
	
	^ refactorings flatCollect: [ :each |  each applicabilityPreconditions ] 
]

{ #category : 'preconditions' }
ReUpFrontPreconditionCheckingCompositeRefactoring >> checkBreakingChangePreconditions [
	"I do not check the preconditions of my refactorings when I run them, so I register their warnings now"

	self model addWarnings: self breakingChangeWarnings
]

{ #category : 'transforming' }
ReUpFrontPreconditionCheckingCompositeRefactoring >> privateTransform [
	"pay attention we are not checking preconditions of children at this level"
	
	refactorings do: [ :each | each privateTransform ]
]

{ #category : 'accessing' }
ReUpFrontPreconditionCheckingCompositeRefactoring >> violators [ 
	^ self breakingChangePreconditions flatCollect: [ :cond | cond violators ]
]
