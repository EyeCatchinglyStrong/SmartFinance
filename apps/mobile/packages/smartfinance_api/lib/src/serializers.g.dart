// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'serializers.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

Serializers _$serializers = (Serializers().toBuilder()
      ..add($Problem.serializer)
      ..add($SyncRecord.serializer)
      ..add(AddPlaceholderRequest.serializer)
      ..add(AdminListBundles200Response.serializer)
      ..add(AdminListDrafts200Response.serializer)
      ..add(AdminListProposals200Response.serializer)
      ..add(AdminLoginRequest.serializer)
      ..add(AdminPasswordChange.serializer)
      ..add(AdminProposalSamples200Response.serializer)
      ..add(AdminProposalSamples200ResponseSamplesInner.serializer)
      ..add(AdminRejectProposalRequest.serializer)
      ..add(AdminSession.serializer)
      ..add(AdminStats.serializer)
      ..add(AdminTemplate.serializer)
      ..add(AdminTemplateList.serializer)
      ..add(AllocateMoneyRequest.serializer)
      ..add(AllocateMoneyResponse.serializer)
      ..add(AltchaChallenge.serializer)
      ..add(AltchaChallengeAlgorithmEnum.serializer)
      ..add(BundleInfo.serializer)
      ..add(CheckStatus.serializer)
      ..add(ClassLevelServer.serializer)
      ..add(ClassifyItem.serializer)
      ..add(ClassifyItemDirectionEnum.serializer)
      ..add(ClassifyItemLocaleEnum.serializer)
      ..add(ClassifyItemTxnTypeEnum.serializer)
      ..add(ClassifyJobRequest.serializer)
      ..add(ClassifyJobStatus.serializer)
      ..add(ClassifyJobStatusStatusEnum.serializer)
      ..add(ClassifyRequest.serializer)
      ..add(ClassifyResponse.serializer)
      ..add(CreateDraftRequest.serializer)
      ..add(CreateDraftRequestSource_Enum.serializer)
      ..add(CreateSettlementRequest.serializer)
      ..add(CreateSettlementRequestMethodEnum.serializer)
      ..add(CreateSpaceExpenseRequest.serializer)
      ..add(CreateSpaceExpenseRequestSplitTypeEnum.serializer)
      ..add(CreateSpaceRequest.serializer)
      ..add(CryptoAsset.serializer)
      ..add(CryptoBalancesRequest.serializer)
      ..add(CryptoBalancesResponse.serializer)
      ..add(CryptoBalancesResponseResultsInner.serializer)
      ..add(CryptoBalancesResponseResultsInnerStatusEnum.serializer)
      ..add(CryptoPrice.serializer)
      ..add(CryptoPricesResponse.serializer)
      ..add(CryptoWalletRef.serializer)
      ..add(CryptoWalletRefChainEnum.serializer)
      ..add(CryptoWalletRefNetworkEnum.serializer)
      ..add(DashboardCategoryTotal.serializer)
      ..add(DashboardSummary.serializer)
      ..add(DeviceChallenge.serializer)
      ..add(DictionaryDelta.serializer)
      ..add(DictionaryDeltaEntriesInner.serializer)
      ..add(DraftTestResult.serializer)
      ..add(FeedbackRequest.serializer)
      ..add(FixtureResult.serializer)
      ..add(InterpretRequest.serializer)
      ..add(InterpretRequestLocaleEnum.serializer)
      ..add(InterpretResponse.serializer)
      ..add(InterpretResponseFilter.serializer)
      ..add(InterpretResponseFilterDirectionEnum.serializer)
      ..add(InterpretResponseFilterMerchantsInner.serializer)
      ..add(InvalidParam.serializer)
      ..add(JoinSpaceRequest.serializer)
      ..add(Liveness.serializer)
      ..add(LivenessStatusEnum.serializer)
      ..add(Me.serializer)
      ..add(MeRoleEnum.serializer)
      ..add(Money.serializer)
      ..add(OtpChannel.serializer)
      ..add(OtpProblem.serializer)
      ..add(ParseStatsBatch.serializer)
      ..add(ParseStatsBatchCountsInner.serializer)
      ..add(PredictionDto.serializer)
      ..add(PredictionDtoAlternativesInner.serializer)
      ..add(PublishBundleRequest.serializer)
      ..add(QualityStats.serializer)
      ..add(QualityStatsBucketsInner.serializer)
      ..add(QualityStatsLevelsInner.serializer)
      ..add(Readiness.serializer)
      ..add(ReadinessChecks.serializer)
      ..add(ReadinessStatusEnum.serializer)
      ..add(RefreshRequest.serializer)
      ..add(RegisterDeviceRequest.serializer)
      ..add(RegisterDeviceRequestPlatformEnum.serializer)
      ..add(RegisterDeviceResponse.serializer)
      ..add(SendOtpRequest.serializer)
      ..add(SendOtpResponse.serializer)
      ..add(Settlement.serializer)
      ..add(SettlementMethodEnum.serializer)
      ..add(SettlementPlan.serializer)
      ..add(SettlementStatusEnum.serializer)
      ..add(SettlementTransfer.serializer)
      ..add(SignedTemplateBundle.serializer)
      ..add(SkeletonBatch.serializer)
      ..add(SkeletonItem.serializer)
      ..add(SpaceDetail.serializer)
      ..add(SpaceDetailMyRoleEnum.serializer)
      ..add(SpaceExpense.serializer)
      ..add(SpaceExpensePage.serializer)
      ..add(SpaceExpenseShare.serializer)
      ..add(SpaceExpenseSplitTypeEnum.serializer)
      ..add(SpaceInvite.serializer)
      ..add(SpaceList.serializer)
      ..add(SpaceMember.serializer)
      ..add(SpaceMemberKindEnum.serializer)
      ..add(SpaceMemberRoleEnum.serializer)
      ..add(SpaceSummary.serializer)
      ..add(SpaceSummaryLastExpense.serializer)
      ..add(SplitParticipant.serializer)
      ..add(SubmitSkeletons202Response.serializer)
      ..add(SyncPullResponse.serializer)
      ..add(SyncPulledRecord.serializer)
      ..add(SyncPushRequest.serializer)
      ..add(SyncPushResponse.serializer)
      ..add(SyncPushResult.serializer)
      ..add(SyncPushResultReasonEnum.serializer)
      ..add(SyncPushResultStatusEnum.serializer)
      ..add(SyncStatus.serializer)
      ..add(SyncTable.serializer)
      ..add(Taxonomy.serializer)
      ..add(TaxonomyCategory.serializer)
      ..add(TaxonomyCategoryKindEnum.serializer)
      ..add(TaxonomyIdMappingInner.serializer)
      ..add(TemplateDraft.serializer)
      ..add(TemplateProposal.serializer)
      ..add(TemplateProposalProvenance.serializer)
      ..add(TemplateProposalStatusEnum.serializer)
      ..add(TokenPair.serializer)
      ..add(TokenPairTokenTypeEnum.serializer)
      ..add(UpdateDraftRequest.serializer)
      ..add(UpdateSpaceRequest.serializer)
      ..add(VerifyOtpRequest.serializer)
      ..add(VerifyOtpResponse.serializer)
      ..add(VoiceCandidate.serializer)
      ..add(VoiceCandidateDirectionEnum.serializer)
      ..add(VoiceCandidateLabelSourceEnum.serializer)
      ..add(VoiceLabelRequest.serializer)
      ..add(VoiceLabelRequestLocaleEnum.serializer)
      ..add(VoiceLabelResponse.serializer)
      ..add(VoiceLabelResponseLevelEnum.serializer)
      ..add(VoiceLabelResponseOutcomeEnum.serializer)
      ..add(VoiceLabelResponseProposalsInner.serializer)
      ..addBuilderFactory(
          const FullType(BuiltList, const [
            const FullType(AdminProposalSamples200ResponseSamplesInner)
          ]),
          () => ListBuilder<AdminProposalSamples200ResponseSamplesInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(AdminTemplate)]),
          () => ListBuilder<AdminTemplate>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(BundleInfo)]),
          () => ListBuilder<BundleInfo>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(ClassifyItem)]),
          () => ListBuilder<ClassifyItem>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(ClassifyItem)]),
          () => ListBuilder<ClassifyItem>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(CryptoAsset)]),
          () => ListBuilder<CryptoAsset>())
      ..addBuilderFactory(
          const FullType(BuiltList,
              const [const FullType(CryptoBalancesResponseResultsInner)]),
          () => ListBuilder<CryptoBalancesResponseResultsInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(CryptoPrice)]),
          () => ListBuilder<CryptoPrice>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(CryptoWalletRef)]),
          () => ListBuilder<CryptoWalletRef>())
      ..addBuilderFactory(
          const FullType(
              BuiltList, const [const FullType(DashboardCategoryTotal)]),
          () => ListBuilder<DashboardCategoryTotal>())
      ..addBuilderFactory(
          const FullType(
              BuiltList, const [const FullType(DictionaryDeltaEntriesInner)]),
          () => ListBuilder<DictionaryDeltaEntriesInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(InvalidParam)]),
          () => ListBuilder<InvalidParam>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(InvalidParam)]),
          () => ListBuilder<InvalidParam>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(Money)]),
          () => ListBuilder<Money>())
      ..addBuilderFactory(
          const FullType(
              BuiltList, const [const FullType(ParseStatsBatchCountsInner)]),
          () => ListBuilder<ParseStatsBatchCountsInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(PredictionDto)]),
          () => ListBuilder<PredictionDto>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(PredictionDto)]),
          () => ListBuilder<PredictionDto>())
      ..addBuilderFactory(
          const FullType(BuiltList,
              const [const FullType(PredictionDtoAlternativesInner)]),
          () => ListBuilder<PredictionDtoAlternativesInner>())
      ..addBuilderFactory(
          const FullType(
              BuiltList, const [const FullType(QualityStatsLevelsInner)]),
          () => ListBuilder<QualityStatsLevelsInner>())
      ..addBuilderFactory(
          const FullType(
              BuiltList, const [const FullType(QualityStatsBucketsInner)]),
          () => ListBuilder<QualityStatsBucketsInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SettlementTransfer)]),
          () => ListBuilder<SettlementTransfer>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SkeletonItem)]),
          () => ListBuilder<SkeletonItem>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SpaceExpense)]),
          () => ListBuilder<SpaceExpense>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SpaceExpenseShare)]),
          () => ListBuilder<SpaceExpenseShare>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SpaceMember)]),
          () => ListBuilder<SpaceMember>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(Settlement)]),
          () => ListBuilder<Settlement>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SpaceSummary)]),
          () => ListBuilder<SpaceSummary>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SplitParticipant)]),
          () => ListBuilder<SplitParticipant>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(String)]),
          () => ListBuilder<String>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(String)]),
          () => ListBuilder<String>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(String)]),
          () => ListBuilder<String>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(FixtureResult)]),
          () => ListBuilder<FixtureResult>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(String)]),
          () => ListBuilder<String>())
      ..addBuilderFactory(
          const FullType(BuiltList,
              const [const FullType(InterpretResponseFilterMerchantsInner)]),
          () => ListBuilder<InterpretResponseFilterMerchantsInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(String)]),
          () => ListBuilder<String>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SyncPulledRecord)]),
          () => ListBuilder<SyncPulledRecord>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SyncPushResult)]),
          () => ListBuilder<SyncPushResult>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(SyncRecord)]),
          () => ListBuilder<SyncRecord>())
      ..addBuilderFactory(
          const FullType(
              BuiltList, const [const FullType(TaxonomyIdMappingInner)]),
          () => ListBuilder<TaxonomyIdMappingInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(TaxonomyCategory)]),
          () => ListBuilder<TaxonomyCategory>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(TemplateDraft)]),
          () => ListBuilder<TemplateDraft>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(TemplateProposal)]),
          () => ListBuilder<TemplateProposal>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(VoiceCandidate)]),
          () => ListBuilder<VoiceCandidate>())
      ..addBuilderFactory(
          const FullType(BuiltList,
              const [const FullType(VoiceLabelResponseProposalsInner)]),
          () => ListBuilder<VoiceLabelResponseProposalsInner>())
      ..addBuilderFactory(
          const FullType(BuiltList, const [const FullType(int)]),
          () => ListBuilder<int>())
      ..addBuilderFactory(
          const FullType(BuiltMap,
              const [const FullType(String), const FullType(CheckStatus)]),
          () => MapBuilder<String, CheckStatus>())
      ..addBuilderFactory(
          const FullType(BuiltMap, const [
            const FullType(String),
            const FullType.nullable(JsonObject)
          ]),
          () => MapBuilder<String, JsonObject?>())
      ..addBuilderFactory(
          const FullType(BuiltMap, const [
            const FullType(String),
            const FullType.nullable(JsonObject)
          ]),
          () => MapBuilder<String, JsonObject?>()))
    .build();

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
