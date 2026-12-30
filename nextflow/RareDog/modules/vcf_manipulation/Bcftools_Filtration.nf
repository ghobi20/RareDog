process Bcftools_Filtration {
        input:
        tuple path(norm_gVCF), path(norm_gVCF_idx)

        output:
        tuple path("${norm_gVCF.simpleName}_filtered.vcf.gz"), path("${norm_gVCF.simpleName}_filtered.vcf.gz.csi")

        script:
        """
	module load bcftools/1.22
        bcftools filter -S . -i "(FILTER=='PASS' | FILTER=='.') & QUAL>30 & FMT/GQ>30 & FMT/DP>10 & ((GT=='RR' & FMT/AD[:1]<=1) | (GT=='AA' & FMT/AD[:0]<=1) | (GT=='het' & FMT/AD[:1]/(FMT/AD[:0]+FMT/AD[:1])>0.2 & FMT/AD[:1]/(FMT/AD[:0]+FMT/AD[:1])<0.8))" ${norm_gVCF} -Oz -o ${norm_gVCF.simpleName}_filtered.vcf.gz
        bcftools index ${norm_gVCF.simpleName}_filtered.vcf.gz
        """
}


