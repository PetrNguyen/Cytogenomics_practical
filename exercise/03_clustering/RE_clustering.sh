#!/bin/bash
# script for clustering of reads by RepeatExplorer
# usage: bash /PATH/script.sh /PATH/inputs/file.fasta <prefix length>

Fasta=$(basename ${1})
TimeStamp=$(date +"%Y%m%d.%H%M")
Outdir=$PWD/RE_${TimeStamp} 
Outfile=${Outdir}/RE_clustering.pbs

mkdir ${Outdir}
cd ${Outdir}

(
cat << EndOfJobScript
#!/bin/bash
#PBS -N RE_clustering
#PBS -l select=1:ncpus=20:mem=1024gb:scratch_local=1400gb:singularity=True
#PBS -l walltime=144:00:00
#PBS -q large_mem@pbs-m1.metacentrum.cz
#PBS -M user@mail
#PBS -m bea
#PBS -o ${Outdir}/stdout.txt
#PBS -e ${Outdir}/stderr.txt

trap 'clean_scratch' TERM EXIT
export TMPDIR=\${SCRATCHDIR}

# test if scratch directory is set
# if scratch directory is not set, issue error message and exit
test -n "$SCRATCHDIR" || { echo >&2 "Variable SCRATCHDIR is not set!"; exit 1; }

cp ${1} \${SCRATCHDIR}
cd \${SCRATCHDIR}

#pull the latest RE image; check it at https://cloud.sylabs.io/library/repeatexplorer/default/repex_tarean
singularity pull --arch amd64 library://repeatexplorer/default/repex_tarean:0.3.12-7a7dc9e 

#set SINGULARITY variables for runtime data
export SINGULARITY_CACHEDIR=\${SCRATCHDIR}
export SINGULARITY_LOCALCACHEDIR=\${SCRATCHDIR}
export SINGULARITY_TMPDIR=\${SCRATCHDIR}

#run RE
singularity exec --bind \${SCRATCHDIR}:/data/ --bind \$SCRATCHDIR:/tmp/ \${SCRATCHDIR}/repex_tarean_0.3.12-7a7dc9e.sif seqclust \
--paired \
--automatic_filtering \
--mincl 0.01 \
--cpu 18 \
--prefix_length ${2} \
--output_dir=/data/output/ \
--max_memory 900000000 \
--cleanup \
--assembly_min 5 \
--taxon METAZOA3.0 \
/data/${Fasta}

#copy outputs and clean scratch
cp -r "\${SCRATCHDIR}/output" ${Outdir} || export CLEAN_SCRATCH=false

EndOfJobScript
) > ${Outfile}

chmod +x ${Outfile}

#qsub ${Outfile}

cd ..






