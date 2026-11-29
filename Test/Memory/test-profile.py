"""Anonymous runtime checks for the Windows Delphi memory profiler."""
import argparse
import json
from pathlib import Path
import subprocess
import tempfile


def run(exe, *args):
    result = subprocess.run([str(exe), *map(str,args)], capture_output=True, timeout=90)
    if result.returncode:
        raise AssertionError(result.stderr.decode('utf-8',errors='replace'))
    return json.loads(result.stdout.decode('utf-8-sig'))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--exe', type=Path, required=True)
    args=parser.parse_args()
    off=run(args.exe, 48,4,2,'repeated',0)
    on=run(args.exe, 48,4,2,'repeated',262144)
    assert off['filesFailed']==on['filesFailed']==0
    assert off['filesParsed']==on['filesParsed']==8
    assert off['binarySHA256']==on['binarySHA256']
    assert off['poolHits']==0 and on['poolHits']>0
    assert all(v<=262144 for v in on['poolPeakEstimatedBytesPerWorker'])
    assert on['attributeStrings']['nodes']==off['attributeStrings']['nodes']>0
    assert on['retainedTreeHeapBytes']>0 and on['sampledParsePeakHeapBytes']>0
    # A heterogeneous corpus cannot grow the dictionary beyond its configured budget.
    unique=run(args.exe, 200,1,1,'unique',512)
    assert unique['poolPeakEstimatedBytesPerWorker'][0]<=512
    with tempfile.TemporaryDirectory(prefix='ast-profile-') as tmp:
        root=Path(tmp); unit=root/'Example.pas'; inc=root/'fields.inc'; bad=root/'Broken.pas'
        unit.write_bytes(('unit Example; interface {$IFDEF JOB_CONTEXT}type TItem = class '+
            '{$I fields.inc} end;{$ELSE}invalid syntax{$ENDIF} '+
            '{$IFOPT R-}invalid syntax{$ENDIF}{$IF INPUT_LEVEL<>7}invalid syntax{$IFEND} '+
            '{$IF HIGH(TExternalLayout)<>31}invalid syntax{$IFEND} '+
            '{$IFDEF VER360}invalid syntax{$ENDIF}implementation end.').encode('utf-16'))
        inc.write_bytes(b'Value: string;\r\nOther: string;')
        bad.write_text('unit Broken; interface implementation procedure Incomplete(',encoding='utf-8')
        manifest=root/'files.txt'; manifest.write_text(str(unit)+'\n'+str(bad)+'\n',encoding='utf-8')
        context=root/'context.json'; context.write_text(json.dumps(dict(schemaVersion=1,
            compilerVersion=36,rtlVersion=36,defines=['JOB_CONTEXT'],includePaths=[str(root)],
            inheritCompilerDefines=False,conditionalSwitches=['R+'],conditionalValues=['INPUT_LEVEL=7'],
            conditionalIntrinsics=['HIGH(TExternalLayout)=31'],
            searchPaths=[],browsingPaths=[])),encoding='utf-8')
        result=run(args.exe, '@'+str(manifest),1,1,'repeated',262144,context)
        assert result['filesParsed']==1 and result['filesFailed']==1
        assert len(result['errors'])==1 and len(result['binarySHA256'])==1
        streamed=run(args.exe, '@'+str(manifest),1,0,'repeated',262144,context)
        assert streamed['filesParsed']==1 and streamed['filesFailed']==1
        assert streamed['binarySHA256']==[]
        missing=root/'NeedsInclude.pas'
        missing.write_text('unit NeedsInclude; interface {$I NotGenerated.inc} implementation end.', encoding='utf-8')
        manifest.write_text(str(missing)+'\n',encoding='utf-8')
        unavailable=run(args.exe,'@'+str(manifest),1,0,'repeated',262144,context)
        assert unavailable['filesParsed']==0 and unavailable['filesFailed']==1
        assert 'Include file not found' in str(unavailable['errors'])
        rejected=subprocess.run([str(args.exe),'@'+str(manifest),'1','1'],capture_output=True,timeout=20)
        assert rejected.returncode!=0
    print('PASS: equivalent ASTs, isolated workers, bounded pools, explicit contexts and streaming retention')


if __name__=='__main__':
    main()
