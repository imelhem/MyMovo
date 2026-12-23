import * as Print from 'expo-print';
import * as Sharing from 'expo-sharing';
import { File, Paths } from 'expo-file-system';
export async function shareReportPdf(html: string, filename: string) {
  const result = await Print.printToFileAsync({
    html,
    width: 595,
    height: 842,
  });
  const file = new File(Paths.cache, filename);
  new File(result.uri).copy(file, { overwrite: true });
  if (await Sharing.isAvailableAsync())
    await Sharing.shareAsync(file.uri, {
      mimeType: 'application/pdf',
      UTI: 'com.adobe.pdf',
      dialogTitle: filename,
    });
  else await Print.printAsync({ uri: file.uri });
}
