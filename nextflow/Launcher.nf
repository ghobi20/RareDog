#!/usr/bin/env nextflow

// Launcher: nf-core/sarek -> RareDog

// Devuelve la ruta absoluta si existe en disco; si no, lo trata como repo (org/nombre)
def resolvePipeline(name) {
    def f = file(name)
    return f.exists() ? f.toString() : name
}

// Construye el comando "nextflow run" de un pipeline hijo
def buildCommand(cfg, runDir) {
    def cmd = "nextflow run '${resolvePipeline(cfg.pipeline)}'"
    if (cfg.revision) cmd += " -r '${cfg.revision}'"
    if (cfg.profile)  cmd += " -profile '${cfg.profile}'"
    if (cfg.config)   cmd += " -c '${file(cfg.config, checkIfExists: true)}'"

    cmd += " -params-file '${runDir}/params.json'"
    cmd += " -work-dir '${runDir}/work' -ansi-log false -resume"
    return cmd
}

def envExports(cfg) {
    return (cfg.env ?: [:]).collect { k, v -> "export ${k}='${v}'" }.join('; ')
}

def checkAbsolute(value, name) {
    if (!value || !(value.toString().startsWith('/') || value.toString().contains('://')))
        error("'${name}' es obligatorio y debe ser una ruta absoluta (valor: ${value})")
}

process SAREK {
    debug true
    cache false   // siempre se invoca; el -resume del hijo decide que repetir

    input:
    val command
    val run_dir
    val exports
    val params_json
    val outdir

    output:
    env 'VCF_PATH'

    script:
    """
    set -euo pipefail
    mkdir -p '${run_dir}'
    cat > '${run_dir}/params.json' <<'JSON'
    ${params_json}
    JSON

    TASK_DIR=\$PWD
    cd '${run_dir}'
    ${exports}
    ${command}
    cd "\$TASK_DIR"

    D='${outdir}/variant_calling/haplotypecaller/joint_variant_calling'
    if [ -s "\$D/joint_germline_recalibrated.vcf.gz" ]; then
        VCF_PATH="\$D/joint_germline_recalibrated.vcf.gz"
    elif [ -s "\$D/joint_germline.vcf.gz" ]; then
        VCF_PATH="\$D/joint_germline.vcf.gz"
    else
        echo "ERROR: sarek termino pero no hay VCF conjunto en \$D" >&2
        exit 1
    fi
    """
}

process RAREDOG {
    debug true
    cache false

    input:
    val vcf
    val command
    val run_dir
    val exports
    val cfg_params
    val vcf_param
    val tbi_param

    script:
    def p = [:] + cfg_params
    p[vcf_param] = vcf.toString()
    if (tbi_param) p[tbi_param] = "${vcf}.tbi".toString()
    def params_json = groovy.json.JsonOutput.toJson(p)
    """
    set -euo pipefail
    test -s '${vcf}'     || { echo "No existe el VCF: ${vcf}" >&2; exit 1; }
    test -s '${vcf}.tbi' || { echo "Falta el indice: ${vcf}.tbi" >&2; exit 1; }

    mkdir -p '${run_dir}'
    cat > '${run_dir}/params.json' <<'JSON'
    ${params_json}
    JSON

    cd '${run_dir}'
    ${exports}
    ${command}
    """
}

workflow {
    def s = params.sarek
    def r = params.RareDog
    if (!s || !r) error("Usa -params-file con las secciones 'sarek' y RareDog'")

    def runs = file(params.runs_dir).toString()
    checkAbsolute(r.params?.outdir, 'RareDog.params.outdir')

    if (params.existing_vcf) {
        checkAbsolute(params.existing_vcf, 'existing_vcf')
        vcf_ch = channel.value(params.existing_vcf)
    } else {
        checkAbsolute(s.params?.outdir, 'sarek.params.outdir')
        checkAbsolute(s.params?.input, 'sarek.params.input')
        if (!s.params.joint_germline) error("sarek.params.joint_germline debe ser true")

        vcf_ch = SAREK(
            buildCommand(s, "${runs}/sarek"),
            "${runs}/sarek",
            envExports(s),
            groovy.json.JsonOutput.toJson(s.params),
            s.params.outdir
        )
    }

    RAREDOG(
        vcf_ch,
        buildCommand(r, "${runs}/RareDog"),
        "${runs}/priorizacion",
        envExports(r),
        r.params,
        r.vcf_param ?: 'vcf',
        r.tbi_param ?: ''
    )
}
