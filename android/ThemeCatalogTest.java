package org.needlezero.companion;
final class ThemeCatalogTest {
    public static void main(String[] args) {
        if(ThemeCatalog.ALL.length<1)throw new AssertionError("empty catalogue");
        java.util.HashSet<String> ids=new java.util.HashSet<>();
        for(ThemeCatalog.Theme t:ThemeCatalog.ALL){
            if(!ids.add(t.id)||ThemeCatalog.approved(t.token(),t.version)!=t)throw new AssertionError("valid approval rejected");
            if(ThemeCatalog.approved(t.token(),0)!=null||ThemeCatalog.approved(t.token(),t.version+1)!=null||ThemeCatalog.approved(t.id+":0",t.version)!=null||ThemeCatalog.approved("",t.version)!=null)throw new AssertionError("invalid approval accepted");
        }
        System.out.println("PASS: Java catalogue and version-bound approvals");
    }
}
