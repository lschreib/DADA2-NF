/*
 * 16S rRNA gene copy number prediction using PICRUSt HSP.
 */

include { PLACE_SEQS as PLACE_SEQS_ARC } from '../../modules/local/picrust2/place_seqs.nf'
include { PLACE_SEQS as PLACE_SEQS_BAC } from '../../modules/local/picrust2/place_seqs.nf'
include { PREDICT_HIDDEN_STATE as PREDICT_HIDDEN_STATE_ARC } from '../../modules/local/picrust2/predict_hidden_state.nf'
include { PREDICT_HIDDEN_STATE as PREDICT_HIDDEN_STATE_BAC } from '../../modules/local/picrust2/predict_hidden_state.nf'
include { MERGE_PREDICTIONS            } from '../../modules/local/picrust2/merge_predictions.nf'

workflow PICRUST_HSP {
    take:
        feature_refseqs_ch

    main:
        PLACE_SEQS_ARC('archaea', feature_refseqs_ch)
        PLACE_SEQS_BAC('bacteria', feature_refseqs_ch)
        PREDICT_HIDDEN_STATE_ARC('archaea', PLACE_SEQS_ARC.out.placement)
        PREDICT_HIDDEN_STATE_BAC('bacteria', PLACE_SEQS_BAC.out.placement)
        MERGE_PREDICTIONS(PLACE_SEQS_ARC.out.placement,
                          PLACE_SEQS_BAC.out.placement,
                          PREDICT_HIDDEN_STATE_ARC.out.nsti_predicted,
                          PREDICT_HIDDEN_STATE_BAC.out.nsti_predicted)

    emit:
        merged_predictions = MERGE_PREDICTIONS.out.merged_predictions
}
