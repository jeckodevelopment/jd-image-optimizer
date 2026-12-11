<?php
/**
 * @copyright 2026 Jecko Development
 * @license GNU General Public License version 2 or later; see LICENSE.
 */
namespace JeckoDevelopment\JDImageOptimizer\Plugin\System\ImageFeedback\Extension;
defined('_JEXEC') or die;
use Joomla\CMS\Document\HtmlDocument;
use Joomla\CMS\Event\Application\BeforeCompileHeadEvent;
use Joomla\CMS\Language\Text;
use Joomla\CMS\Plugin\CMSPlugin;
use Joomla\CMS\Plugin\PluginHelper;
use Joomla\Event\SubscriberInterface;

final class ImageFeedbackPlugin extends CMSPlugin implements SubscriberInterface
{
    protected $autoloadLanguage = false;

    public static function getSubscribedEvents(): array
    {
        return ['onBeforeCompileHead' => 'onBeforeCompileHead'];
    }

    public function onBeforeCompileHead(BeforeCompileHeadEvent $event): void
    {
        $app = $this->getApplication();
        if (!$app->isClient('administrator') || $app->getInput()->getCmd('option') !== 'com_media'
            || $app->getInput()->getCmd('view', 'media') !== 'media'
            || !$app->getIdentity()->authorise('core.create', 'com_media')
            || !PluginHelper::isEnabled('media-action', 'jd_imageoptimizer')) { return; }
        $doc = $app->getDocument();
        if (!$doc instanceof HtmlDocument) { return; }
        $this->loadLanguage();
        $doc->addScriptOptions('jdimageoptimizer.imagefeedback', [
            'missing' => Text::_('PLG_SYSTEM_JD_IMAGEFEEDBACK_MISSING'),
        ]);
        $doc->getWebAssetManager()->registerAndUseScript(
            'jdimageoptimizer.imagefeedback',
            'media/plg_system_jd_imagefeedback/js/feedback.js',
            ['version' => 'auto'],
            ['defer' => true],
            ['core', 'messages']
        );
    }
}

