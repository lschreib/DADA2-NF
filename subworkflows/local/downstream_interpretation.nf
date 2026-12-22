/*
 * Downstream interpretation subworkflow.
 * Optional tools are gated by user parameters.
 */

include { FAPROTAX_INTERPRET    } from '../../modules/local/downstream/faprotax_interpret.nf'
include { FUNGUILD_INTERPRET    } from '../../modules/local/downstream/funguild_interpret.nf'
include { EUKFUNC_INTERPRET     } from '../../modules/local/downstream/eukfunc_interpret.nf'
include { PICRUST_HSP           } from './picrust_hsp.nf'

workflow DOWNSTREAM_INTERPRETATION {
    take:
        feature_table_ch
        feature_refseqs_ch

    main:
        if (params.run_faprotax) {
            FAPROTAX_INTERPRET(feature_table_ch)
        }

        if (params.run_funguild) {
            FUNGUILD_INTERPRET(feature_table_ch)
        }

        if (params.run_eukfunc) {
            EUKFUNC_INTERPRET(feature_table_ch)
        }

        if (params.run_picrust) {
                PICRUST_HSP(feature_refseqs_ch)
        }

    emit:
        faprotax = params.run_faprotax ? FAPROTAX_INTERPRET.out.faprotax_output : Channel.empty()
        funguild = params.run_funguild ? FUNGUILD_INTERPRET.out.funguild_output : Channel.empty()
        eukfunc  = params.run_eukfunc  ? EUKFUNC_INTERPRET.out.eukfunc_output : Channel.empty()
}
