process HardFiltering_Indels {
        input:
        path(joint_gVCF)
	path(joint_gVCF_idx)

        output:
        tuple path("joint.indelfilt.vcf.gz"), path("joint.indelfilt.vcf.gz.tbi")

        script:
        """
	#Just the indels will be hard filtered, as we still don't have a highly validated indel dataset for dogs to perform the VQSR step.
	gatk SelectVariants -V ${joint_gVCF} --select-type-to-exclude INDEL --select-type-to-exclude MIXED -O others.vcf.gz
        gatk SelectVariants -V ${joint_gVCF} --select-type-to-include INDEL --select-type-to-include MIXED -O indels.vcf.gz

        gatk VariantFiltration -V indels.vcf.gz -O indels.filt.vcf.gz \
        --filter-name QD2 -filter "QD < 2.0" \
        --filter-name QUAL30 -filter "QUAL < 30.0" \
        --filter-name FS200 -filter "FS > 200.0" \
        --filter-name RPRS20 -filter "ReadPosRankSum < -20.0"

        gatk MergeVcfs -I others.vcf.gz -I indels.filt.vcf.gz -O joint.indelfilt.vcf.gz
	"""
}
