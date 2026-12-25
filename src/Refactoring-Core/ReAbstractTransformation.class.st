Class {
	#name : 'ReAbstractTransformation',
	#superclass : 'Object',
	#instVars : [
		'model',
		'options'
	],
	#classVars : [
		'RefactoringOptions'
	],
	#category : 'Refactoring-Core-Refactorings',
	#package : 'Refactoring-Core',
	#tag : 'Refactorings'
}

{ #category : 'displaying' }
ReAbstractTransformation class >> basicMenuItemString [

	^ self subclassResponsibility
]

{ #category : 'cleanup' }
ReAbstractTransformation class >> cleanUp [
	"RefactoringOptions holds on to blocks, we should make sure to recreate them
	 so the block references the current method"
	self initializeRefactoringOptions
]

{ #category : 'class initialization' }
ReAbstractTransformation class >> initialize [
	self initializeRefactoringOptions
]

{ #category : 'private - initialization' }
ReAbstractTransformation class >> initializeRefactoringOptions [
	RefactoringOptions := IdentityDictionary new.
	RefactoringOptions
		at: #implementorToInline
		put: [ :ref :imps | self error: #implementorToInline ];

		at: #methodName
		put: [ :methodName :ref | self error: #methodName ];
		
		at: #selectVariableToMoveTo
		put: [ :ref :class :selector | self error: #selectVariableToMoveTo ];

		at: #variableTypes
		put: [ :ref :types :selected | self error: #variableTypes ];

		at: #shouldNotCreateExtraBindings
		put: [ :ref :string | self error: #shouldNotCreateExtraBindings ];

		at: #alreadyDefined
		put: [ :ref :cls :selector |  self error: #alreadyDefined ];

		at: #openBrowser
		put: [ :ref :env |  self error: #openBrowser ]

]

{ #category : 'testing' }
ReAbstractTransformation class >> isTransformation [

	^ false
]

{ #category : 'displaying' }
ReAbstractTransformation class >> menuItemString [

	^ (self isTransformation
		   ifTrue: [ '(T) ' ]
		   ifFalse: [ '' ]) , self basicMenuItemString
]

{ #category : 'accessing' }
ReAbstractTransformation class >> refactoringOptions [
	^ RefactoringOptions
]

{ #category : 'preconditions' }
ReAbstractTransformation >> applicabilityPreconditions [

	^ #(  )
]

{ #category : 'private' }
ReAbstractTransformation >> buildParametersForSelector: aSelector [
	"(self new buildParametersForSelector: #cratpoc:freeFloc:) >>> #('param1' 'param2')"
	
	| params |
	params := OrderedCollection new. 
	1 
		to: aSelector numArgs 
		do: [ :i | params add: 'param', i asString ].
	^ params asArray
]

{ #category : 'private' }
ReAbstractTransformation >> buildSelectorString: aSelector [

	aSelector numArgs = 0 ifTrue: [^aSelector].
	^ self buildSelectorString: aSelector
		withPermuteMap: (1 to: aSelector numArgs)
]

{ #category : 'private' }
ReAbstractTransformation >> buildSelectorString: aSelector withPermuteMap: aPermutationCollection [

	aSelector numArgs == 0 ifTrue: [^aSelector asString].
	^ self 
		buildSelectorString: aSelector
		withPermuteMap: aPermutationCollection 
		andNewArguments: #()
]

{ #category : 'private' }
ReAbstractTransformation >> buildSelectorString: aSelector withPermuteMap: aPermutationCollection andNewArguments: anArgumentsCollection [
	| stream keywords |
	aSelector numArgs == 0 ifTrue: [^aSelector asString].
	stream := WriteStream on: String new.
	keywords := aSelector keywords.
	keywords with: aPermutationCollection
		do:
			[:each :i |
			stream
				nextPutAll: each.
				i < 0
				ifTrue:
					[ stream
						nextPut: Character space;
						nextPut: $(;
						nextPutAll: (anArgumentsCollection at: i abs) argValue;
						nextPut: $)]
				ifFalse:
					[stream
						nextPutAll: ' ``@arg';
						nextPutAll: i asString ].
			stream nextPut: Character space.
			].
	^stream contents
]

{ #category : 'accessing' }
ReAbstractTransformation >> changes [

	^ self model changes
]

{ #category : 'printing' }
ReAbstractTransformation >> changesToDisplayIn: aBrowser [

	^ (self changes changes collect: [:change | 
			change onSystemEnvironment: self model environment systemDictionary])
				flatCollect: [:e | e changesToDisplayIn: aBrowser ]
]

{ #category : 'scripting api - conditions' }
ReAbstractTransformation >> checkApplicabilityPreconditions [
	"Check a preconditions and raise an error on violations. This method is part of the scripting API since it raises an error."
	
	| failedPreconditions |
	failedPreconditions := self failedApplicabilityPreconditions.
	failedPreconditions ifEmpty: [ ^ self ].
	RBRefactoringError signalFor: failedPreconditions
]

{ #category : 'condition definitions' }
ReAbstractTransformation >> checkInstanceVariableName: aName in: aClass [
	^RBCondition checkInstanceVariableName: aName in: aClass
]

{ #category : 'scripting api - conditions' }
ReAbstractTransformation >> checkPreconditions [

	self checkApplicabilityPreconditions
]

{ #category : 'condition definitions' }
ReAbstractTransformation >> classExist [

	| className |
	^ RBCondition
		  withBlock: [ self definingClass isNotNil ]
		  errorString: 'Class named ' , className , ' does not exist' 
]

{ #category : 'private' }
ReAbstractTransformation >> convertMethod: selector for: aClass using: searchReplacer [
	"Convert the parse tree for selector using the searchReplacer. If a
	change is made then compile it into the changeBuilder."

	| parseTree |
	parseTree := aClass parseTreeForSelector: selector.
	parseTree ifNil: [ ^ self ].
	( searchReplacer executeTree: parseTree )
		ifTrue: [ aClass compileTree: searchReplacer tree ]
]

{ #category : 'accessing' }
ReAbstractTransformation >> copyOptionsFrom: aDictionary [
	| dict |
	dict := self options.
	dict == self class refactoringOptions
		ifTrue: [^self options: aDictionary copy].
	dict keysAndValuesDo:
			[:key :value |
			value == (self class refactoringOptions at: key ifAbsent: [nil])
				ifTrue: [ dict at: key put: (aDictionary at: key) ]].
	(aDictionary keys difference: dict keys) do:
		[ :e | dict at: e put: (aDictionary at: e) ].
	self options: dict
]

{ #category : 'private' }
ReAbstractTransformation >> collectWarningsDuring: aBlock andSignal: selectionBlock [
	"Collect in the model the warnings reported while aBlock runs. Then signal, all together, those that selectionBlock answers.
	If aBlock fails, the problem behind a warning can be the cause, so signal the warnings before passing the error.
	When the refactoring does not go on, the model forgets the collected warnings, but not the changes: start again with a new model."

	| alreadyKept signalNewWarnings |
	self model collectsWarnings ifTrue: [ ^ aBlock value ].
	alreadyKept := self model warnings size.
	signalNewWarnings := [
	                     self signalKeptWarnings: (selectionBlock value: (self model warnings allButFirst: alreadyKept)) ].
	[
	[ self model collectWarningsDuring: aBlock ]
		on: Error
		do: [ :error |
			"we are still inside collectWarningsDuring:"
			self model signalWarningsDuring: signalNewWarnings.
			error pass ].
	signalNewWarnings value ] ifCurtailed: [ self model keepOnlyFirstWarnings: alreadyKept ]
]

{ #category : 'utilities' }
ReAbstractTransformation >> defaultEnvironment [

	^ RBBrowserEnvironment new
]

{ #category : 'preconditions' }
ReAbstractTransformation >> eagerlyCheckApplicabilityPreconditions [

	self applicabilityPreconditions do: [ :cond |
		cond check ifFalse: [ RBRefactoringError signalFor: { cond } ] ]
]

{ #category : 'transforming' }
ReAbstractTransformation >> execute [
	"Check precondition, execute the transformation that produces changes and finally execute the changes. This method is part of the scripting API. It should not be called from the driver."
	
	self generateChanges.
	self performChanges
]

{ #category : 'accessing' }
ReAbstractTransformation >> failedApplicabilityMessage [

	| failedConditions |
	
	failedConditions := self failedApplicabilityPreconditions.
	failedConditions ifEmpty: [ ^ nil ].
	
	^ String cr join:
		(failedConditions collect: [ :condition | condition errorString ])
]

{ #category : 'preconditions' }
ReAbstractTransformation >> failedApplicabilityPreconditions [
	"Returne the failed preconditions without raising error. It should only be called by drivers."
	
	^ self applicabilityPreconditions reject: [ :cond | cond check ]
]

{ #category : 'scripting api - executing' }
ReAbstractTransformation >> generateChanges [
	"Prepare, check the preconditions, perform the actual transformation (i.e., creating a list of changes that can be accessible using the changes message), and return the changes. This method should not be invoked from drivers since drivers usually check in finer grained mode the preconditions - and that this stage they already checked the preconditions.

	Errors stop the refactoring at once, after the warnings reported until then. Warnings are about the complete result: they are signaled once, all together, when the changes of all the steps are in the model and before anything is applied to the system."

	self model hasWarningMode ifTrue: [ ^ self generateChangesOfStep ].
	self
		collectWarningsDuring: [ self generateChangesOfStep ]
		andSignal: [ :warnings | warnings ].
	^ self changes
]

{ #category : 'transforming' }
ReAbstractTransformation >> generateChangesFor: aRefactoring [
	"I will generate changes and save them in the model, BUT I will not apply them!
	Use me when a refactorings is composed of multiple other refactorings"

	"Execute the argument but passing the receiver options to that refactoring"
	aRefactoring copyOptionsFrom: self options.
	aRefactoring model: self model.
	aRefactoring generateChanges
]

{ #category : 'private' }
ReAbstractTransformation >> generateChangesOfStep [

	self prepareForExecution.
	self checkPreconditions.
	self privateTransform.
	^ self changes
]

{ #category : 'testing' }
ReAbstractTransformation >> isValidSelector: aString [
	"Returns the boolean true if aString is a valid selector (name of method).
	 For checking if there is symbol like me used as a selector, see Symbol>>#isSelectorSymbol"

	"Pay attention RBCondition >> #isValidSelector is returning a Condition object."
	^ OCScanner isSelector: aString
]

{ #category : 'accessing' }
ReAbstractTransformation >> model [

	^ model
		ifNil: [ model := (RBNamespace onEnvironment: self defaultEnvironment )
				name: 'Changes for ', self class name asString;
				yourself
			]
		ifNotNil: [ model ]
]

{ #category : 'accessing' }
ReAbstractTransformation >> model: aRBNamespace [

	model := aRBNamespace
]

{ #category : 'To be removed' }
ReAbstractTransformation >> openBrowserOn: anEnvironment [

	^ (self options at: #openBrowser)
		value: self value: anEnvironment
]

{ #category : 'accessing' }
ReAbstractTransformation >> options [

	^ options ifNil: [ options := self class refactoringOptions copy ]
]

{ #category : 'accessing' }
ReAbstractTransformation >> options: aDictionary [

	options := aDictionary
]

{ #category : 'parsing' }
ReAbstractTransformation >> parseTreeRewriter [
	^ self parseTreeRewriterClass new
]

{ #category : 'parsing' }
ReAbstractTransformation >> parseTreeRewriterClass [
	^ OCParseTreeRewriter
]

{ #category : 'parsing' }
ReAbstractTransformation >> parseTreeSearcher [
	^ self parseTreeSearcherClass new
]

{ #category : 'parsing' }
ReAbstractTransformation >> parseTreeSearcherClass [
	^ OCParseTreeSearcher
]

{ #category : 'parsing' }
ReAbstractTransformation >> parserClass [
	^ OCParser
]

{ #category : 'transforming' }
ReAbstractTransformation >> performChanges [
	
	self performChanges: self changes
]

{ #category : 'transforming' }
ReAbstractTransformation >> performChanges: aCompositeChange [
	"Perform the changes contained in a composite change"
	
	ReChangeManager instance
		performCompositeChange: aCompositeChange
]

{ #category : 'utilities' }
ReAbstractTransformation >> poolVariableNamesFor: aClass [

	| pools |
	pools := Set new.
	aClass withAllSuperclasses do:
			[ :each |
			each allPoolDictionaryNames do:
					[ :pool |
					pools addAll: (self poolVariableNamesIn: pool asSymbol) ] ].
	^pools
]

{ #category : 'utilities' }
ReAbstractTransformation >> poolVariableNamesIn: poolName [

	^ (self model classNamed: poolName) classPool keys
]

{ #category : 'preconditions' }
ReAbstractTransformation >> preconditions [
	"By default we define applicabilityPreconditions, if you need to check
	breakingChangePreconditions, you need to override me"
	^ self applicabilityPreconditions
]

{ #category : 'transforming' }
ReAbstractTransformation >> prepareForExecution [
	"I am empty by default. You can override me to initialize your instance variables just before execution 
	and/or to validate the structural prerequisites required for proper operation.
	I am typicaly a place where names (of classes, methods, etc.) are converted to RB model entities."
]

{ #category : 'transforming' }
ReAbstractTransformation >> privateTransform [ 

	self subclassResponsibility 
]

{ #category : 'testing' }
ReAbstractTransformation >> recordsOwnWarnings [
	"Whether the warnings I signal are kept in the model. See signalWarning:"

	^ true
]

{ #category : 'exceptions' }
ReAbstractTransformation >> refactoringError: aString [
	^ RBRefactoringError signal: aString
]

{ #category : 'accessing' }
ReAbstractTransformation >> refactoringErrorClass [

	^ RBRefactoringError 
]

{ #category : 'exceptions' }
ReAbstractTransformation >> refactoringWarning: aString [
	^ self signalWarning: (RBRefactoringWarning new
			   messageText: aString;
			   yourself)
]

{ #category : 'exceptions' }
ReAbstractTransformation >> refactoringWarning: aString with: aBlock [
	^ self signalWarning: (RBRefactoringWarning new
			   actionBlock: aBlock;
			   messageText: aString;
			   yourself)
]

{ #category : 'requests' }
ReAbstractTransformation >> requestMethodNameFor: aMethodName [
	^(self options at: #methodName) cull: aMethodName cull: self
]

{ #category : 'utilities' }
ReAbstractTransformation >> safeAccessorNameFor: aClass basedOn: aString [
	"Creates an unused method name containing aString"

	| baseString newString hasParam i |
	baseString := aString copy.
	baseString at: 1 put: baseString first asLowercase.
	newString := baseString.
	hasParam := newString last = $:.
	hasParam ifTrue: [
		baseString := newString copyFrom: 1 to: newString size - 1 ].
	newString asSymbol isBinary ifTrue: [ 
		^ baseString asSymbol ].
	i := 0.
	[ aClass hierarchyDefinesMethod: newString asSymbol ] whileTrue: [
		i := i + 1.
		newString := baseString , i printString , (hasParam
			              ifTrue: [ ':' ]
			              ifFalse: [ '' ]) ].
	^ newString asSymbol
]

{ #category : 'requests' }
ReAbstractTransformation >> selectVariableToMoveMethodTo: aSelector class: aClass [
	^(self options at: #selectVariableToMoveTo)
		value: self
		value: aClass
		value: aSelector
]

{ #category : 'requests' }
ReAbstractTransformation >> selectVariableTypesFrom: initialTypeCollection selected: selectedTypeCollection [
	^ (self options at: #variableTypes)
		value: self
		value: initialTypeCollection
		value: selectedTypeCollection
]

{ #category : 'accessing' }
ReAbstractTransformation >> setOption: aSymbol toUse: aBlock [
	"Unshare on usage"
	
	| dict |
	dict := self options.
	dict == self class refactoringOptions ifTrue: [dict := dict copy].
	dict at: aSymbol put: aBlock.
	self options: dict
]

{ #category : 'requests' }
ReAbstractTransformation >> shouldNotCreateExtraBindings: aString [
	^(self options at: #shouldNotCreateExtraBindings) value: self value: aString
]

{ #category : 'requests' }
ReAbstractTransformation >> shouldOverride: aSelector in: aClass [
	^(self options at: #alreadyDefined)
		value: self
		value: aClass
		value: aSelector
]

{ #category : 'condition definitions' }
ReAbstractTransformation >> trueCondition [
	^ RBCondition true
]

{ #category : 'private' }
ReAbstractTransformation >> signalKeptWarnings: warnings [
	"Signal one warning for all of warnings. The model already keeps them."

	| warning |
	warnings ifEmpty: [ ^ self ].
	warning := warnings size = 1
		           ifTrue: [ warnings first copy ]
		           ifFalse: [
			           RBRefactoringWarning new
				           failedPreconditions: (warnings flatCollect: [ :each | each failedPreconditions ifNil: [ #(  ) ] ]);
				           messageText: (String cr join: (warnings collect: [ :each | each messageText ]));
				           yourself ].
	self signalWarning: warning keeping: #(  )
]

{ #category : 'exceptions' }
ReAbstractTransformation >> signalWarning: aWarning [
	"Signal aWarning and, if the refactoring goes on, keep it in the model as my own."

	aWarning refactoring: self.
	^ self signalWarning: aWarning keeping: aWarning asSingleWarnings
]

{ #category : 'exceptions' }
ReAbstractTransformation >> signalWarning: aWarning keeping: singleWarnings [
	"Signal aWarning and, if the refactoring goes on, keep singleWarnings in the model, next to the changes they are about.
	Refactorings that share a model collect their warnings in the same place.
	singleWarnings are built before signaling, because their messages describe the model as it is now.
	When a handler abandons the refactoring we do not return from the signal, so nothing is kept.
	A model that collects warnings keeps them without signaling. See RBNamespace>>collectWarningsDuring:"

	| answer |
	aWarning refactoring: self.
	answer := self model collectsWarnings ifFalse: [ aWarning signal ].
	singleWarnings do: [ :each |
		each refactoring recordsOwnWarnings ifTrue: [ self model addWarning: each ] ].
	^ answer
]

{ #category : 'private' }
ReAbstractTransformation >> uniqueMethodNameFor: anInteger [
	"anInteger is the number of arguments/parameters"
	| before after index name |
	before := 'a'.
	after := ''.
	anInteger timesRepeat: [after := after , 'z:'].
	index := 0.

	[name := before , index printString , after.
	(Symbol findInterned: name) isNotNil]
			whileTrue: [index := index + 1].
	^name asSymbol
]

{ #category : 'exceptions' }
ReAbstractTransformation >> warnBeforeAskingAgain: aString [
	"Tell the user at once why an input was refused, before asking for it again. This is not about the result, so the model does not keep it."

	^ RBRefactoringWarning signal: aString
]
